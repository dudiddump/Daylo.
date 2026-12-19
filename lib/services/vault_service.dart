import 'geoapify_places_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'synced_photo_service.dart';

class VaultService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final SyncedPhotoService _photos = SyncedPhotoService();

  static const moods = <String, String>{
    'exhausted': '😫 Tired',
    'neutral': '😐 Meh',
    'good': '🙂 Good',
    'excited': '😆 Fun!',
    'amazing': '🥰 Loved it',
  };

  String get uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('User belum login.');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _events(String userId) =>
      _db.collection('users').doc(userId).collection('canonEvents');

  Future<void> updateMemory({
    required String canonId,
    required String location,
    required String story,
    required String? mood,
    DayloPlace? selectedPlace,
  }) async {
    if (location.trim().length > 100 || story.trim().length > 500) {
      throw ArgumentError('Location or story is too long.');
    }
    if (mood != null && !moods.containsKey(mood)) {
      throw ArgumentError('Invalid mood.');
    }
    final ref = _events(uid).doc(canonId);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw StateError('Memory not found.');
      transaction.update(ref, {
        'location': location.trim(),
        if (selectedPlace != null && selectedPlace.name == location.trim()) ...{
          'placeId': selectedPlace.id,
          'placeMapsQuery': '${selectedPlace.lat},${selectedPlace.lon}',
        } else if (location.trim() != snapshot.data()?['location']) ...{
          'placeId': FieldValue.delete(),
          'placeMapsQuery': FieldValue.delete(),
        },
        'story': story.trim(),
        'mood': mood,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Returns false if memory deletion succeeded but photo cleanup failed.
  Future<bool> deleteMemory(String canonId) async {
    final userId = uid;
    final ref = _events(userId).doc(canonId);
    final photoId = await _db.runTransaction<String?>((transaction) async {
      final snapshot = await transaction.get(ref);
      final data = snapshot.data();
      if (data == null) return null;
      transaction.delete(ref);
      return data['photoId'] as String?;
    });
    if (photoId == null || photoId.isEmpty) return true;
    try {
      await _photos.deletePhoto(uid: userId, photoId: photoId);
      return true;
    } catch (_) {
      return false;
    }
  }
}

