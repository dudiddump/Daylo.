import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'user_service.dart';
import 'gamification_service.dart';
import 'geoapify_places_service.dart';
import 'shared_lore_state.dart';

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
  CollectionReference<Map<String, dynamic>> get identities =>
      _db.collection('castIdentities');

  // Public discovery and minimal identity have separate lifecycles. A
  // hidden profile still has a name and progress for known cast members.
  Stream<Map<String, dynamic>?> watchPerson(String id) {
    return Stream<Map<String, dynamic>?>.multi((controller) {
      Map<String, dynamic>? basic, visible;
      var basicReady = false, visibleReady = false;
      Object? basicError, visibleError;
      void emit() {
        if (!basicReady || !visibleReady) return;
        if (basic == null && visible == null) {
          final error = basicError ?? visibleError;
          if (error != null) {
            controller.addError(error);
          } else {
            controller.add(null);
          }
          return;
        }
        controller.add({
          ...?visible,
          ...?basic,
          'discoverable': visible != null,
        });
      }
      final publicSub = profiles.doc(id).snapshots().listen((doc) {
        visibleError = null;
        visible = doc.data();
        visibleReady = true;
        emit();
      }, onError: (Object error) {
        visibleError = error;
        visible = null;
        visibleReady = true;
        emit();
      });
      final identitySub = identities.doc(id).snapshots().listen((doc) {
        basicError = null;
        basic = doc.data();
        basicReady = true;
        emit();
      }, onError: (Object error) {
        basicError = error;
        basic = null;
        basicReady = true;
        emit();
      });
      controller.onCancel = () async {
        await publicSub.cancel();
        await identitySub.cancel();
      };
    }, isBroadcast: true);
  }

  Future<void> syncCastIdentity(Map<String, dynamic> profile, GameStats stats) async {
    final username = profile['username']?.toString().trim() ?? '';
    final name = (profile['fullName'] ?? username).toString().trim();
    if (username.isEmpty || username.length > 80 || name.isEmpty || name.length > 80) {
      throw StateError('Complete your name and username in Me.');
    }
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    final fields = <String, dynamic>{
      'username': username,
      'name': name,
      'level': stats.level,
      'canonCount': stats.count,
      'points': stats.points,
      'streak': stats.streak,
      'lastActiveDay': stats.lastActiveDay ?? 0,
    };
    final ref = identities.doc(uid);
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      if (current != null && fields.entries.every((e) => current[e.key] == e.value)) return;
      tx.set(ref, {...fields, 'updatedAt': FieldValue.serverTimestamp()});
    });
  }
  Future<void> syncOwnIdentity() async {
    final ref = _db.collection('users').doc(uid);
    const server = GetOptions(source: Source.server);
    final profile = (await ref.get(server)).data();
    if (profile == null) throw StateError('Profile not found.');
    final quests = await ref.collection('quests').where('status', isEqualTo: 'completed').get(server);
    await syncCastIdentity(profile, GameStats.fromQuests(
      quests.docs.map((doc) => doc.data()), DateTime.now(),
    ));
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchFriends() =>
      links.where('members', arrayContains: uid).snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> watchPlans() =>
      plans.where('members', arrayContains: uid).snapshots();

  String pairId(String other) {
    final pair = [uid, other]..sort();
    return pair.join('_');
  }

  Future<Map<String, dynamic>> _publicFields() async {
    final own = (await _db.collection('users').doc(uid)
        .get(const GetOptions(source: Source.server))).data();
    final username = own?['username']?.toString().trim() ?? '';
    final name = (own?['fullName'] ?? username).toString().trim();
    if (username.isEmpty || username.length > 80 || name.isEmpty || name.length > 80) {
      throw StateError('Check your name and username in Me.');
    }
    // Never publish an offline/stale avatar if the cloud request fails.
    final bytes = await UserService().getProfilePicture(requireCloud: true);
    final avatar = bytes == null || bytes.isEmpty ? null : await _thumbnail(bytes);
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Sign in again.');
    }
    return {
      'username': username,
      'usernameLower': username.toLowerCase(),
      'name': name,
      if (avatar != null) 'avatarBase64': avatar,
    };
  }

  Future<String> _thumbnail(Uint8List bytes) async {
    // A maximum 96px thumbnail, not an original or a private storage URL.
    final original = await ui.instantiateImageCodec(bytes);
    late final int width, height;
    try {
      final frame = await original.getNextFrame();
      try {
        width = frame.image.width;
        height = frame.image.height;
      } finally {
        frame.image.dispose();
      }
    } finally {
      original.dispose();
    }
    final scale = 96 / (width > height ? width : height);
    final codec = await ui.instantiateImageCodec(bytes,
      targetWidth: (width * scale).round().clamp(1, 96).toInt(),
      targetHeight: (height * scale).round().clamp(1, 96).toInt());
    try {
      final frame = await codec.getNextFrame();
      try {
        final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) throw StateError('Could not create profile thumbnail.');
        final encoded = base64Encode(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes));
        if (encoded.length > 60000) throw StateError('Profile thumbnail is too large.');
        return encoded;
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  Future<void> publishProfile() async {
    final fields = await _publicFields();
    await profiles.doc(uid).set({...fields, 'updatedAt': FieldValue.serverTimestamp()});
  }

  /// Refresh only an already-discoverable profile. Updating or removing a
  /// private avatar never turns discoverability on.
  Future<void> refreshDiscoverableProfile() async {
    final ref = profiles.doc(uid);
    final initial = await ref.get(const GetOptions(source: Source.server));
    if (!initial.exists) return;
    final fields = await _publicFields();
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      if (current == null) return; // Hidden while the picture was loading.
      if (current['updatedAt'] != initial.data()?['updatedAt']) {
        // A newer profile update (or hide/re-enable) won the race.
        return;
      }
      if (current['username'] == fields['username'] &&
          current['usernameLower'] == fields['usernameLower'] &&
          current['name'] == fields['name'] &&
          current['avatarBase64'] == fields['avatarBase64']) return;
      // Replacing (rather than merging) removes an old public thumbnail if
      // the owner has removed their private profile picture.
      tx.set(ref, {...fields, 'updatedAt': FieldValue.serverTimestamp()});
    });
  }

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
    required DateTime end,
    DayloPlace? place,
  }) async {
    if (other == uid || title.trim().isEmpty || !date.isAfter(DateTime.now()) || !end.isAfter(date)) {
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
      'endsAt': Timestamp.fromDate(end),
      if (place != null && place.name == location.trim()) ...{
        'placeId': place.id,
        'placeMapsQuery': '${place.lat},${place.lon}',
      },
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
      if (!sharedLoreEnded(p, DateTime.now())) {
        throw StateError('Confirm after the scheduled end time.');
      }
      if (p[sender ? 'senderDone' : 'receiverDone'] == true) return;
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
          !sharedLoreEnded(plan, DateTime.now()) ||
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
        if (plan['endsAt'] != null) 'endsAt': plan['endsAt'],
        if (plan['placeId'] != null) ...{
          'plannedPlaceId': plan['placeId'],
          'mapsQuery': plan['placeMapsQuery'],
        },
        'people': 2,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}

