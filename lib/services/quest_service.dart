import '../core/constants/activity_presentation.dart';

import 'dart:math';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/activity.dart';
import '../core/constants/activity_catalog.dart';
import '../core/constants/quest_guides.dart';

class QuestService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String get uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('User belum login.');
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> get userRef =>
      _db.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> get questsRef =>
      userRef.collection('quests');
  String get todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  DocumentReference<Map<String, dynamic>> get dailyRef =>
      userRef.collection('dailyQuests').doc(todayKey);
  static const budgetLabels = <String, String>{
    'any': 'Any Budget (No limit)',
    'free': 'Free Adventure Only (Rp0)',
    'student': 'Student Budget (Rp1 - Rp100.000)',
    'custom': 'Custom budget',
    'little': 'Little Treat (Rp100.001 - Rp500.000)',
    'main': 'Main Character Mode (Rp500.001+)',
  };
  // DAYLO_PRICE_POLICY
  bool _matchesBudget(Activity a, String budget, int? low, int? high) =>
      budget == 'custom'
          ? dayloMatchesRange(a.id, a.minCost, a.maxCost, low!, high!)
          : dayloMatchesBudget(a.id, a.minCost, a.maxCost, budget);

  void _validateBudget(String budget, int? low, int? high) {
    if (!budgetLabels.containsKey(budget) ||
        (budget == 'custom' && (low == null || high == null || low < 0 || high < low))) {
      throw ArgumentError('Invalid budget range.');
    }
  }

  Activity pickActivity(
    List<String> vibes, {
    List<String> excluded = const [],
    String budget = 'any',
    int? low,
    int? high,
  }) {
    _validateBudget(budget, low, high);
    final available = ActivityCatalog.activities
        .where(
          (a) =>
              a.companions.contains('solo') &&
              (questGuides[a.id]?.minimumPeople ?? 1) == 1 &&
              !excluded.contains(a.id) &&
              _matchesBudget(a, budget, low, high),
        )
        .toList();
    if (available.isEmpty) {
      throw StateError(
        'No more different adventures in this budget. Keep your current quest.',
      );
    }
    final preferred = available
        .where((a) => vibes.contains(a.category))
        .toList();
    final pool = preferred.isNotEmpty ? preferred : available;
    return pool[Random().nextInt(pool.length)];
  }

  Map<String, dynamic> activityData(Activity a) => {
    'activityId': a.id,
    'title': a.title,
    'description': a.description,
    'category': a.category,
    'minCost': a.minCost,
    'maxCost': a.maxCost,
    'duration': a.duration,
    'mapsQuery': a.mapsQuery,
  };
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchDailyQuest({String? dateKey}) {
    var received = false;
    return userRef.collection('dailyQuests').doc(dateKey ?? todayKey)
        .snapshots()
        .map((snapshot) {
          received = true;
          return snapshot;
        })
        .timeout(const Duration(seconds: 12), onTimeout: (sink) {
          if (!received) {
            sink.addError(TimeoutException('DayDrop is taking too long.'));
            sink.close();
          }
        });
  }
  Future<void> revealDailyQuest(
    List<String> vibes, {
    String budget = 'any',
    int? low,
    int? high,
  }) async {
    _validateBudget(budget, low, high);
    final ref = dailyRef;
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (snapshot.exists) return;
      final activity = pickActivity(vibes, budget: budget, low: low, high: high);
      tx.set(ref, {
        ...activityData(activity),
        'date': ref.id,
        'budgetChoice': budget,
        if (budget == 'custom') 'budgetLow': low,
        if (budget == 'custom') 'budgetHigh': high,
        'rerolls': 0,
        'accepted': false,
        'seenActivityIds': [activity.id],
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> rerollDailyQuest(List<String> vibes) async {
    final ref = dailyRef;
    await _db.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null || data['accepted'] == true) {
        throw StateError('Reveal an unaccepted quest first.');
      }
      final rerolls = (data['rerolls'] as num?)?.toInt() ?? 0;
      if (rerolls >= 3) throw StateError('No Plot Twists left today.');
      final excluded = (data['seenActivityIds'] as List? ?? [])
          .whereType<String>()
          .toList();
      final activity = pickActivity(
        vibes,
        excluded: excluded,
        budget: data['budgetChoice']?.toString() ?? 'any',
        low: (data['budgetLow'] as num?)?.toInt(),
        high: (data['budgetHigh'] as num?)?.toInt(),
      );
      tx.update(ref, {
        ...activityData(activity),
        'rerolls': rerolls + 1,
        'seenActivityIds': [...excluded, activity.id],
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> acceptDailyQuest() async {
    final ref = dailyRef;
    final quest = questsRef.doc('daily_${ref.id}');
    await _db.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      final existing = await tx.get(quest);
      if (data == null) throw StateError('Daily quest not found.');
      if (data['accepted'] == true && existing.exists) return;
      if (data['accepted'] == true || existing.exists) {
        throw StateError('Daily quest status is inconsistent.');
      }
      final minimum = questGuides[data['activityId']]?.minimumPeople ?? 1;
      tx.set(quest, {
        ...data,
        'source': 'dayDrop',
        'status': 'active',
        'people': minimum,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(ref, {
        'accepted': true,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchQuests() =>
      questsRef.orderBy('createdAt', descending: true).snapshots();
  Future<String> addPersonalQuest({
    required String title,
    required String description,
  }) async {
    if (title.trim().isEmpty) throw ArgumentError('Quest title is required.');
    final doc = await questsRef.add({
      'title': title.trim(),
      'description': description.trim(),
      'source': 'personal',
      'status': 'active',
      'people': 1,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<String> addActivityQuest(
    Activity activity, {
    required int people,
    Map<String, String> selectedFriends = const {},
    String? plannedLocation,
    String? plannedPlaceId,
  }) async {
    if (selectedFriends.length > people - 1 ||
        selectedFriends.containsKey(uid)) {
      throw StateError('Choose friends within your participant count.');
    }
    if (people < (questGuides[activity.id]?.minimumPeople ?? 1)) {
      throw StateError('More participants required.');
    }
    final doc = await questsRef.add({
      ...activityData(activity),
      'source': 'outside',
      'status': 'active',
      'people': people,
      if (plannedLocation != null && plannedLocation.trim().isNotEmpty)
        'plannedLocation': String.fromCharCodes(plannedLocation.trim().runes.take(50)),
      if (plannedPlaceId != null && plannedPlaceId.isNotEmpty)
        'plannedPlaceId': plannedPlaceId,
      if (selectedFriends.isNotEmpty)
        'plannedFriends': Map<String, String>.of(selectedFriends),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<void> deleteQuest(String questId) async {
    final ref = questsRef.doc(questId);
    await _db.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null) return;
      if (data['source'] == 'dayDrop' ||
          data['source'] == 'miniDrop' ||
          data['status'] == 'completed') {
        throw StateError('This quest cannot be deleted.');
      }
      tx.delete(ref);
    });
  }
}

