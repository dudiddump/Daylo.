import 'geoapify_places_service.dart';
import 'shared_lore_state.dart';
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
    required DateTime end,
    DayloPlace? place,
  }) async {
    final members = [uid, ...friends.toSet()];
    if (members.length < 3 ||
        members.length > 4 ||
        friends.contains(uid) ||
        title.trim().isEmpty ||
        !date.isAfter(DateTime.now()) || !end.isAfter(date)) {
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
      'endsAt': Timestamp.fromDate(end),
      if (place != null && place.name == location.trim()) ...{
        'placeId': place.id,
        'placeMapsQuery': '${place.lat},${place.lon}',
      },
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> accept(String id) => plans.doc(id).update({
    'accepted': FieldValue.arrayUnion([uid]),
    'updatedAt': FieldValue.serverTimestamp(),
  });
  Future<void> confirm(String id, {List<String>? attendees}) async {
    final ref = plans.doc(id);
    await _db.runTransaction((tx) async {
      final p = (await tx.get(ref)).data();
      if (p == null || p['status'] != 'open' ||
          !sharedLoreMembers(p).contains(uid) ||
          !((p['accepted'] as List?) ?? const []).contains(uid) ||
          !sharedLoreEnded(p, DateTime.now())) {
        throw StateError('Accept the plan and wait until the scheduled end.');
      }
      final done = List<String>.from(p['done'] as List);
      if (p['attendees'] == null && !groupLoreComplete(p)) {
        if (attendees == null || !validAttendanceProposal(p, uid, attendees)) {
          throw StateError('Select at least two accepted attendees, including yourself.');
        }
        tx.update(ref, {
          'attendees': attendees,
          'done': [...done.toSet(), if (!done.contains(uid)) uid],
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      }
      if (attendees != null && p['attendees'] != null &&
          (attendees.length != sharedLoreAttendees(p).length ||
              !sharedLoreAttendees(p).toSet().containsAll(attendees))) {
        throw StateError('Attendance was updated by your cast. Review the new list.');
      }
      if (!sharedLoreAttendees(p).contains(uid)) {
        throw StateError('You are not on the attendance list.');
      }
      if (done.contains(uid)) return;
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
      final attendees = sharedLoreAttendees(p);
      if (!attendees.contains(uid) || !groupLoreComplete(p) ||
          !sharedLoreEnded(p, DateTime.now())) {
        throw StateError('Every listed attendee must confirm first.');
      }
      tx.set(ref, {
        'title': p['title'],
        'description': p['description'],
        'plannedLocation': p['location'],
        'source': 'sharedLore',
        'category': 'social',
        'sharedPlanId': id,
        'scheduledAt': p['scheduledAt'],
        if (p['endsAt'] != null) 'endsAt': p['endsAt'],
        if (p['placeId'] != null) ...{
          'plannedPlaceId': p['placeId'],
          'mapsQuery': p['placeMapsQuery'],
        },
        'people': attendees.length,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
