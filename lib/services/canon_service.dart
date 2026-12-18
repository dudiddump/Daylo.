import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'synced_photo_service.dart';
import 'geoapify_places_service.dart';

class CanonService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final SyncedPhotoService _photoService = SyncedPhotoService();

  String get uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User belum login.');
    }

    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> get userRef {
    return _db.collection('users').doc(uid);
  }

  CollectionReference<Map<String, dynamic>> get canonRef {
    return userRef.collection('canonEvents');
  }

  // COMPLETE QUEST

  Future<void> completeQuest({
    required String questId,
    required Uint8List photo,
    required String location,
    required String story,
    required String? mood,
    DayloPlace? selectedPlace,
  }) async {
    final userId = uid;

    if (questId.isEmpty) {
      throw ArgumentError('Quest ID is required.');
    }

    if (photo.isEmpty) {
      throw ArgumentError('Photo is required.');
    }

    if (location.trim().length > 100) {
      throw ArgumentError('Location is too long.');
    }

    if (story.trim().length > 500) {
      throw ArgumentError('Story is too long.');
    }

    const validMoods = ['exhausted', 'neutral', 'good', 'excited', 'amazing'];

    if (mood != null && !validMoods.contains(mood)) {
      throw ArgumentError('Invalid mood.');
    }

    final userDocument = _db.collection('users').doc(userId);

    final questDocument = userDocument.collection('quests').doc(questId);

    final canonDocument = userDocument.collection('canonEvents').doc(questId);

    // CHECK QUEST BEFORE SAVING PHOTO

    final initialQuest = await questDocument.get(
      const GetOptions(source: Source.server),
    );

    final initialData = initialQuest.data();

    if (initialData == null) {
      throw StateError('Quest not found.');
    }

    if (initialData['status'] != 'active') {
      throw StateError('Quest is no longer active.');
    }

    // GENERATE UNIQUE PHOTO ID

    final photoId = userDocument.collection('canonEvents').doc().id;

    // UPLOAD PHOTO BEFORE SAVING FIRESTORE METADATA

    await _photoService.savePhoto(uid: userId, photoId: photoId, bytes: photo);

    // SAVE CANON AND UPDATE QUEST ATOMICALLY

    try {
      await _db.runTransaction((transaction) async {
        final questSnapshot = await transaction.get(questDocument);

        final canonSnapshot = await transaction.get(canonDocument);

        final quest = questSnapshot.data();

        if (quest == null) {
          throw StateError('Quest not found.');
        }

        if (quest['status'] != 'active') {
          throw StateError('Quest already completed.');
        }

        if (canonSnapshot.exists) {
          throw StateError('Canon Event already exists.');
        }

        // Recheck the original SharedLore plan, including older quests that
        // did not store scheduledAt. Do not trust a date copied by the UI.
        if (quest['source'] == 'sharedLore') {
          final id = quest['sharedPlanId']?.toString() ?? '';
          if (id.isEmpty) throw StateError('SharedLore plan unavailable.');
          final group = ((quest['people'] as num?)?.toInt() ?? 2) > 2;
          final plan = (await transaction.get(
            _db.collection(group ? 'groupPlans' : 'sharedPlans').doc(id),
          )).data();
          if (plan == null ||
              plan['status'] != (group ? 'open' : 'accepted') ||
              plan['members'] is! List ||
              !(plan['members'] as List).contains(userId)) {
            throw StateError('SharedLore plan unavailable.');
          }
          final date = plan['scheduledAt'];
          if (date is! Timestamp || DateTime.now().isBefore(date.toDate())) {
            throw StateError('Make it Canon after the scheduled time.');
          }
          final confirmed = group
              ? ((plan['done'] as List?) ?? const []).toSet().containsAll(plan['members'] as List)
              : plan['senderDone'] == true && plan['receiverDone'] == true;
          if (!confirmed) throw StateError('Everyone must confirm the activity first.');
        }

        // CREATE CANON EVENT

        transaction.set(canonDocument, {
          'questId': questId,

          'title': quest['title']?.toString() ?? 'Untitled Quest',

          'description': quest['description']?.toString() ?? '',

          'source': quest['source']?.toString() ?? 'personal',

          'category': quest['category']?.toString() ?? 'personal',

          'people': (quest['people'] as num?)?.toInt() ?? 1,

          'location': location.trim(),
          if (selectedPlace != null && location.trim() == selectedPlace.name) ...{
            'placeId': selectedPlace.id,
            'placeMapsQuery': '${selectedPlace.lat},${selectedPlace.lon}',
          } else if (location.trim().isNotEmpty &&
              location.trim() == quest['plannedLocation'] &&
              (quest['plannedPlaceId']?.toString() ?? '').isNotEmpty) ...{
            'placeId': quest['plannedPlaceId'],
            'placeMapsQuery': quest['mapsQuery'],
          },

          'story': story.trim(),

          'mood': mood,

          'photoId': photoId,

          // Preserve the existing Firestore rule-compatible metadata.
          // The photo service now uses private cloud storage plus a local cache.
          'photoStorage': 'local',

          'completedAt': FieldValue.serverTimestamp(),

          'createdAt': FieldValue.serverTimestamp(),
        });

        // UPDATE QUEST STATUS

        transaction.update(questDocument, {
          'status': 'completed',

          'canonId': questId,

          'completedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (_) {
      // CHECK SERVER BEFORE REMOVING PHOTO

      try {
        final saved = await canonDocument.get(
          const GetOptions(source: Source.server),
        );

        if (saved.data()?['photoId'] == photoId) {
          // The transaction was committed successfully.
          return;
        }

        await _photoService.deletePhoto(uid: userId, photoId: photoId);
      } catch (_) {
        // Keep the photo if server status is uncertain.
      }

      rethrow;
    }
  }

  // WATCH ALL CANON EVENTS

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCanonEvents() {
    return canonRef.orderBy('completedAt', descending: true).snapshots();
  }

  // WATCH SINGLE CANON EVENT

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchCanonEvent(
    String canonId,
  ) {
    return canonRef.doc(canonId).snapshots();
  }

  Future<Uint8List?> getCanonPhoto(String photoId) {
    return _photoService.getPhoto(uid: uid, photoId: photoId);
  }
}

