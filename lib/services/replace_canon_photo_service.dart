import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'synced_photo_service.dart';

class ReplaceCanonPhotoService {
  Future<void> replace(String canonId, Uint8List bytes) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in again.');
    final photos = SyncedPhotoService();
    final events = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('canonEvents');
    final ref = events.doc(canonId);
    final newId = events.doc().id;
    await photos.savePhoto(uid: uid, photoId: newId, bytes: bytes);
    String? oldId;
    try {
      oldId = await FirebaseFirestore.instance.runTransaction<String?>((
        tx,
      ) async {
        final data = (await tx.get(ref)).data();
        if (data == null) throw StateError('Memory not found.');
        tx.update(ref, {
          'photoId': newId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return data['photoId'] as String?;
      });
    } catch (_) {
      // Do not discard a new photo if commit outcome is uncertain.
      try {
        final current = (await ref.get(const GetOptions(source: Source.server)))
            .data();
        if (current?['photoId'] == newId) return;
        await photos.deletePhoto(uid: uid, photoId: newId);
      } catch (_) {
        /* Keep local data if server is unavailable. */
      }
      rethrow;
    }
    if (oldId != null && oldId.isNotEmpty && oldId != newId) {
      try {
        await photos.deletePhoto(uid: uid, photoId: oldId);
      } catch (_) {
        /* Cloud update already committed. */
      }
    }
  }
}
