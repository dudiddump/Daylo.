import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_photo_service.dart';
import 'synced_photo_service.dart';

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User belum login.');
    }

    return user.uid;
  }

  // GET USER PROFILE

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUserProfile() {
    return _firestore.collection('users').doc(uid).snapshots(includeMetadataChanges: true);
  }

  // The private cloud avatar is authoritative across devices.
  Future<Uint8List?> getProfilePicture({bool requireCloud = false}) async {
    final owner = uid;
    final cloud = CloudPhotoService();
    unawaited(SyncedPhotoService().syncLegacyPhotos(owner));
    final key = 'daylo_avatar_$owner';
    Uint8List? old;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = prefs.getString(key);
      if (encoded != null) old = base64Decode(encoded);
    } catch (_) {
      // No readable offline cache.
    }
    try {
      var remote = await cloud.get(owner, CloudPhotoService.avatarId);
      if (remote.bytes == null && !remote.removed && old != null) {
        // Migrate a legacy photo only if another device has not uploaded one.
        if (await cloud.upload(
          owner, CloudPhotoService.avatarId, old, migrate: true,
        )) {
          return _auth.currentUser?.uid == owner ? old : null;
        }
        remote = await cloud.get(owner, CloudPhotoService.avatarId);
      }
      if (_auth.currentUser?.uid != owner) return null;
      await _cacheAvatar(owner, remote.bytes);
      return remote.bytes;
    } catch (_) {
      if (requireCloud) rethrow;
      return _auth.currentUser?.uid == owner ? old : null;
    }
  }

  Future<void> setProfilePicture(Uint8List? bytes) async {
    final owner = uid;
    final cloud = CloudPhotoService();
    if (bytes == null) {
      await cloud.delete(owner, CloudPhotoService.avatarId);
    } else {
      if (bytes.isEmpty || bytes.length > 512 * 1024) {
        throw ArgumentError('Choose a photo under 512 KB.');
      }
      await cloud.upload(owner, CloudPhotoService.avatarId, bytes);
    }
    await _cacheAvatar(owner, bytes);
  }

  Future<void> _cacheAvatar(String owner, Uint8List? bytes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'daylo_avatar_$owner';
      if (bytes == null) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, base64Encode(bytes));
      }
    } catch (_) {
      // Cloud write succeeded; local cache is optional.
    }
  }

  // UPDATE THEME

  Future<void> updateTheme(String theme) async {
    await _firestore.collection('users').doc(uid).update({
      'theme': theme,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

