import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GroupLoreService {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get plans =>
      _db.collection('groupPlans');
  Stream<QuerySnapshot<Map<String, dynamic>>> watchPlans() =>
      plans.where('members', arrayContains: uid).snapshots();
  Future<void> create({
    required List<String> friends,
    required String title,
    required String location,
    required String description,
    required DateTime date,
  }) async {
    final members = [uid, ...friends.toSet()];
    if (members.length < 3 ||
        members.length > 4 ||
        friends.contains(uid) ||
        title.trim().isEmpty ||
        !date.isAfter(DateTime.now())) {
      throw StateError('Choose 2–3 friends, a title and a future date.');
    }
    final id = 'g_${plans.doc().id}';
    await plans.doc(id).set({
      'members': members,
      'organizer': uid,
      'accepted': [uid],
      'done': <String>[],
      'title': title.trim(),
      'location': location.trim(),
      'description': description.trim(),
      'scheduledAt': Timestamp.fromDate(date),
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> accept(String id) => plans.doc(id).update({
    'accepted': FieldValue.arrayUnion([uid]),
    'updatedAt': FieldValue.serverTimestamp(),
  });
  Future<void> confirm(String id) async {
    final ref = plans.doc(id);
    await _db.runTransaction((tx) async {
      final p = (await tx.get(ref)).data();
      if (p == null || p['status'] != 'open') {
        throw StateError('Plan unavailable.');
      }
      final members = (p['members'] as List?) ?? const [];
      final accepted = (p['accepted'] as List?) ?? const [];
      final date = p['scheduledAt'];
      if (!members.contains(uid) || !accepted.toSet().containsAll(members) ||
          date is! Timestamp || DateTime.now().isBefore(date.toDate())) {
        throw StateError('Everyone must accept and the scheduled time must arrive.');
      }
      tx.update(ref, {
        'done': FieldValue.arrayUnion([uid]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
  Future<void> cancel(String id) => plans.doc(id).update({
    'status': 'cancelled',
    'updatedAt': FieldValue.serverTimestamp(),
  });
  DocumentReference<Map<String, dynamic>> questRef(String id) =>
      _db.collection('users').doc(uid).collection('quests').doc('shared_$id');
  Future<void> claim(String id) async {
    final ref = questRef(id);
    await _db.runTransaction((tx) async {
      final p = (await tx.get(plans.doc(id))).data();
      final q = await tx.get(ref);
      if (q.exists) {
        return;
      }
      if (p == null || p['status'] != 'open') {
        throw StateError('Plan unavailable.');
      }
      final members = List<String>.from(p['members'] as List);
      final done = List<String>.from(p['done'] as List);
      final date = p['scheduledAt'];
      if (!members.contains(uid) || !done.toSet().containsAll(members) ||
          date is! Timestamp || DateTime.now().isBefore(date.toDate())) {
        throw StateError('Everyone must confirm first.');
      }
      tx.set(ref, {
        'title': p['title'],
        'description': p['description'],
        'plannedLocation': p['location'],
        'source': 'sharedLore',
        'category': 'social',
        'sharedPlanId': id,
        'scheduledAt': p['scheduledAt'],
        'people': members.length,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
