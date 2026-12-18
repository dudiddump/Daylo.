import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'cloud_photo_service.dart';
import 'local_photo_service.dart';

/// Storage is authoritative for new photos. Hive is an offline cache and
/// provides a source for migrating photos from older versions of DAYLO.
class SyncedPhotoService {
  final _cloud = CloudPhotoService();
  final _local = LocalPhotoService();
  static final _background = <String, Future<void>>{};
  static final _stopped = <String>{};
  static String _synced(String uid, String id) => '${uid}_synced_$id';
  static String _pending(String uid, String id) => '${uid}_pending_delete_$id';

  Future<void> _cache(String uid, String id, Uint8List bytes) async {
    try {
      await _local.savePhoto(uid: uid, photoId: id, bytes: bytes);
      final box = await _local.getBox();
      await box.put(_synced(uid, id), '1');
    } catch (_) {
      // The authoritative cloud photo is already safe.
    }
  }

  Future<void> savePhoto({
    required String uid,
    required String photoId,
    required Uint8List bytes,
  }) async {
    if (bytes.isEmpty || bytes.length > LocalPhotoService.maxPhotoSize) {
      throw ArgumentError('Choose a photo under 2 MB.');
    }
    await _cloud.upload(uid, photoId, bytes);
    await _cache(uid, photoId, bytes);
  }

  Future<Uint8List?> getPhoto({
    required String uid,
    required String photoId,
  }) async {
    if (FirebaseAuth.instance.currentUser?.uid != uid) return null;
    Uint8List? local;
    try {
      final box = await _local.getBox();
      if (box.containsKey(_pending(uid, photoId))) return null;
      local = await _local.getPhoto(uid: uid, photoId: photoId);
      if (local != null && box.containsKey(_synced(uid, photoId))) {
        return FirebaseAuth.instance.currentUser?.uid == uid ? local : null;
      }
    } catch (_) {
      // Cache unavailable: continue to cloud.
    }

    try {
      final remote = await _cloud.get(uid, photoId);
      if (remote.bytes != null) {
        await _cache(uid, photoId, remote.bytes!);
        return FirebaseAuth.instance.currentUser?.uid == uid ? remote.bytes : null;
      }
      if (local == null || _stopped.contains(uid)) return null;
      // Do not resurrect photos of deleted/replaced memories from stale devices.
      final events = await FirebaseFirestore.instance.collection('users')
          .doc(uid).collection('canonEvents')
          .where('photoId', isEqualTo: photoId).limit(1)
          .get(const GetOptions(source: Source.server));
      if (events.docs.isEmpty) return null;
      final migrated = await _cloud.upload(uid, photoId, local, migrate: true);
      if (migrated) {
        await _cache(uid, photoId, local);
        return FirebaseAuth.instance.currentUser?.uid == uid ? local : null;
      }
      final existing = await _cloud.get(uid, photoId);
      if (existing.bytes != null) await _cache(uid, photoId, existing.bytes!);
      return FirebaseAuth.instance.currentUser?.uid == uid ? existing.bytes : null;
    } catch (_) {
      // Old local-only memories remain available offline. Reopening the
      // memory on the original device retries migration.
      return FirebaseAuth.instance.currentUser?.uid == uid ? local : null;
    }
  }

  Future<void> deletePhoto({
    required String uid,
    required String photoId,
  }) async {
    // Record a retry before attempting a potentially interrupted network call.
    try {
      final box = await _local.getBox();
      await box.put(_pending(uid, photoId), '1');
      await _local.deletePhoto(uid: uid, photoId: photoId);
      await box.delete(_synced(uid, photoId));
    } catch (_) {
      // Still attempt cloud deletion.
    }
    await _cloud.delete(uid, photoId);
    try {
      final box = await _local.getBox();
      await _local.deletePhoto(uid: uid, photoId: photoId);
      await box.deleteAll([_pending(uid, photoId), _synced(uid, photoId)]);
    } catch (_) {
      // The cloud object has been removed; retry local cleanup when possible.
    }
  }

  /// Called on sign-in, so legacy photos sync even without opening each card.
  Future<void> syncLegacyPhotos(String uid) {
    if (_stopped.contains(uid)) return Future.value();
    final running = _background[uid];
    if (running != null) return running;
    final job = _syncLegacyPhotos(uid);
    _background[uid] = job;
    return job.whenComplete(() { _background.remove(uid); });
  }

  Future<void> stopBackgroundSync(String uid) async {
    _stopped.add(uid);
    final running = _background[uid];
    if (running != null) await running;
  }

  Future<void> _syncLegacyPhotos(String uid) async {
    try {
      await retryPendingDeletes(uid);
      if (_stopped.contains(uid) || FirebaseAuth.instance.currentUser?.uid != uid) return;
      final box = await _local.getBox();
      final prefix = '${uid}_';
      final ids = box.keys.whereType<String>()
          .where((key) => key.startsWith(prefix))
          .map((key) => key.substring(prefix.length))
          .where((id) => RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(id))
          .where((id) => !box.containsKey(_synced(uid, id)))
          .toList();
      if (ids.isEmpty) return;
      final profile = await FirebaseFirestore.instance.collection('users')
          .doc(uid).get(const GetOptions(source: Source.server));
      if (profile.data()?['deletionPending'] == true || !profile.exists) return;
      for (final id in ids) {
        if (_stopped.contains(uid) || FirebaseAuth.instance.currentUser?.uid != uid) return;
        await getPhoto(uid: uid, photoId: id);
      }
    } catch (_) {
      // Existing local photos survive and can retry on another session.
    }
  }

  Future<void> retryPendingDeletes(String uid) async {
    try {
      final box = await _local.getBox();
      final prefix = '${uid}_pending_delete_';
      final ids = box.keys.whereType<String>().where((k) => k.startsWith(prefix))
          .map((k) => k.substring(prefix.length)).toList();
      for (final id in ids) {
        if (_stopped.contains(uid) || FirebaseAuth.instance.currentUser?.uid != uid) return;
        try {
          await deletePhoto(uid: uid, photoId: id);
        } catch (_) {
          // Retain retry marker.
        }
      }
    } catch (_) {
      // Cache may be temporarily unavailable.
    }
  }
}
