import 'dart:convert';
import 'dart:ui' as ui;

import 'user_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SocialService {
  SocialService() : uid = FirebaseAuth.instance.currentUser!.uid;
  final String uid;
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get profiles =>
      _db.collection('publicProfiles');
  CollectionReference<Map<String, dynamic>> get links =>
      _db.collection('friendships');
  CollectionReference<Map<String, dynamic>> get plans =>
      _db.collection('sharedPlans');

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchMe() =>
      profiles.doc(uid).snapshots();
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchPerson(String id) =>
      profiles.doc(id).snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> watchFriends() =>
      links.where('members', arrayContains: uid).snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> watchPlans() =>
      plans.where('members', arrayContains: uid).snapshots();

  String pairId(String other) {
    final pair = [uid, other]..sort();
    return pair.join('_');
  }

  Future<void> publishProfile() async {
    final own = (await _db.collection('users').doc(uid).get()).data();
    final username = own?['username']?.toString().trim() ?? '';
    final name = (own?['fullName'] ?? username).toString().trim();
    if (username.isEmpty ||
        username.length > 80 ||
        name.isEmpty ||
        name.length > 80) {
      throw StateError('Check your name and username in Me.');
    }
    await profiles.doc(uid).set({
      'username': username,
      'usernameLower': username.toLowerCase(),
      'name': name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> shareAvatar() async {
    final bytes = await UserService().getProfilePicture();
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Add a profile picture in Me first.');
    }
    final original = await ui.instantiateImageCodec(bytes);
    final frame = await original.getNextFrame();
    final width = frame.image.width;
    final height = frame.image.height;
    frame.image.dispose();
    original.dispose();
    final scale = 96 / (width > height ? width : height);
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: (width * scale).round().clamp(1, 96).toInt(),
      targetHeight: (height * scale).round().clamp(1, 96).toInt(),
    );
    try {
      final small = await codec.getNextFrame();
      try {
        final png = await small.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (png == null) {
          throw StateError('Could not create a profile thumbnail.');
        }
        final encoded = base64Encode(
          png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        );
        if (encoded.length > 60000) {
          throw StateError('Profile thumbnail is too large.');
        }
        await profiles.doc(uid).update({
          'avatarBase64': encoded,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } finally {
        small.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  Future<void> removeAvatar() => profiles.doc(uid).update({
    'avatarBase64': FieldValue.delete(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> hideProfile() => profiles.doc(uid).delete();

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> search(
    String input,
  ) async {
    final q = input.trim().toLowerCase().replaceFirst(RegExp(r'^@'), '');
    if (q.length < 2) {
      return [];
    }
    final result = await profiles
        .orderBy('usernameLower')
        .startAt([q])
        .endAt(['$q\uf8ff'])
        .limit(20)
        .get();
    return result.docs.where((doc) => doc.id != uid).toList();
  }

  Future<void> sendRequest(String other) async {
    if (other == uid) {
      throw StateError('Cannot add yourself.');
    }
    final members = [uid, other]..sort();
    await links.doc(pairId(other)).set({
      'members': members,
      'sender': uid,
      'receiver': other,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> acceptRequest(String id) => links.doc(id).update({
    'status': 'accepted',
    'updatedAt': FieldValue.serverTimestamp(),
  });
  Future<void> removeLink(String id) => links.doc(id).delete();

  Future<void> invite({
    required String other,
    required String title,
    required String location,
    required String description,
    required DateTime date,
  }) async {
    if (other == uid || title.trim().isEmpty || !date.isAfter(DateTime.now())) {
      throw StateError('Choose a friend, title and future time.');
    }
    final members = [uid, other]..sort();
    await plans.add({
      'members': members,
      'sender': uid,
      'receiver': other,
      'friendshipId': pairId(other),
      'title': title.trim(),
      'location': location.trim(),
      'description': description.trim(),
      'scheduledAt': Timestamp.fromDate(date),
      'status': 'pending',
      'senderDone': false,
      'receiverDone': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> acceptPlan(String id) => plans.doc(id).update({
    'status': 'accepted',
    'updatedAt': FieldValue.serverTimestamp(),
  });
  Future<void> cancelPlan(String id) => plans.doc(id).update({
    'status': 'cancelled',
    'updatedAt': FieldValue.serverTimestamp(),
  });
  Future<void> confirmPlan(String id, bool sender) async {
    final ref = plans.doc(id);
    await _db.runTransaction((tx) async {
      final p = (await tx.get(ref)).data();
      if (p == null || p['status'] != 'accepted' ||
          p[sender ? 'sender' : 'receiver'] != uid) {
        throw StateError('Plan is not accepted or unavailable.');
      }
      final date = p['scheduledAt'];
      if (date is! Timestamp || DateTime.now().isBefore(date.toDate())) {
        throw StateError('Confirm after the scheduled time.');
      }
      tx.update(ref, {
        (sender ? 'senderDone' : 'receiverDone'): true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  DocumentReference<Map<String, dynamic>> questRef(String planId) => _db
      .collection('users')
      .doc(uid)
      .collection('quests')
      .doc('shared_$planId');
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchSharedQuest(
    String planId,
  ) => questRef(planId).snapshots();

  Future<void> addSharedQuest(String id) async {
    final ref = questRef(id);
    final planRef = plans.doc(id);
    await _db.runTransaction((tx) async {
      final plan = (await tx.get(planRef)).data();
      final existing = await tx.get(ref);
      if (existing.exists) {
        return;
      }
      if (plan == null ||
          plan['status'] != 'accepted' ||
          !(plan['members'] is List && (plan['members'] as List).contains(uid)) ||
          plan['scheduledAt'] is! Timestamp ||
          DateTime.now().isBefore((plan['scheduledAt'] as Timestamp).toDate()) ||
          plan['senderDone'] != true ||
          plan['receiverDone'] != true) {
        throw StateError('Both friends must confirm the activity.');
      }
      tx.set(ref, {
        'title': plan['title'],
        'description': plan['description'],
        'plannedLocation': plan['location'],
        'source': 'sharedLore',
        'category': 'social',
        'sharedPlanId': id,
        'scheduledAt': plan['scheduledAt'],
        'people': 2,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
