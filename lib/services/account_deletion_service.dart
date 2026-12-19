import 'shared_lore_state.dart';
import 'timeline_import_service.dart';
import 'offline_plan.dart';
import 'cloud_photo_service.dart';
import 'synced_photo_service.dart';
import 'daylo_google_auth.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountDeletionService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  static const _server = GetOptions(source: Source.server);

  Future<void> _purge(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    while (true) {
      final docs = (await collection.limit(8).get(_server)).docs;
      if (docs.isEmpty) {
        return;
      }
      final batch = _db.batch();
      for (final doc in docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }

  bool _complete(Map<String, dynamic> data, bool group) {
    if (!group) {
      return data['senderDone'] == true && data['receiverDone'] == true;
    }
    return groupLoreComplete(data);
  }

  Future<void> _cancelPlans(
    String uid,
    String collection, {
    required bool group,
  }) async {
    final docs =
        (await _db
                .collection(collection)
                .where('members', arrayContains: uid)
                .get(_server))
            .docs;
    for (final doc in docs) {
      await _db.runTransaction((tx) async {
        final data = (await tx.get(doc.reference)).data();
        if (data == null ||
            data['status'] == 'cancelled' ||
            (group && data['attendees'] is List && !sharedLoreAttendees(data).contains(uid)) ||
            _complete(data, group)) {
          return;
        }
        tx.update(doc.reference, {
          'status': 'cancelled',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    }
  }

  Future<void> _clearLocal(String uid, String email) async {
    // Same Hive box and UID prefix as LocalPhotoService.
    if (!Hive.isBoxOpen('daylo_canon_photos')) {
      await Hive.initFlutter();
    }
    final box = Hive.isBoxOpen('daylo_canon_photos')
        ? Hive.box<String>('daylo_canon_photos')
        : await Hive.openBox<String>('daylo_canon_photos');
    await box.deleteAll(
      box.keys
          .where((key) => key is String && key.startsWith('${uid}_'))
          .toList(),
    );
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove('daylo_avatar_$uid')) {
      throw StateError('Could not clear local avatar.');
    }
    if (prefs.getString('daylo_local_login_email') == email) {
      if (!await prefs.remove('daylo_local_login_username') ||
          !await prefs.remove('daylo_local_login_email')) {
        throw StateError('Could not clear saved login.');
      }
    }
  }

  Future<void> deleteAccount(
    String password,
    void Function(String) progress,
  ) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw StateError('Sign in with email first.');
    }
    final uid = user.uid;
    Future<void> verifyIdentity() async {
      if (DayloGoogleAuth.hasPassword(user)) {
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: email, password: password),
        );
      } else {
        await DayloGoogleAuth.reauthenticateGoogle(user);
      }
    }

    progress('Verifying your password...');
    await verifyIdentity();
    final profile = _db.collection('users').doc(uid);
    progress('Locking your account for deletion...');
    await profile.update({'deletionPending': true});
    progress('Hiding public profile and cancelling unfinished plans...');
    await _db.collection('publicProfiles').doc(uid).delete();
    await _db.collection('castIdentities').doc(uid).delete();
    await _cancelPlans(uid, 'sharedPlans', group: false);
    await _cancelPlans(uid, 'groupPlans', group: true);
    final links = _db
        .collection('friendships')
        .where('members', arrayContains: uid);
    while (true) {
      final docs = (await links.limit(8).get(_server)).docs;
      if (docs.isEmpty) {
        break;
      }
      final batch = _db.batch();
      for (final doc in docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    progress('Removing private photos from the cloud...');
    await verifyIdentity();
    await SyncedPhotoService().stopBackgroundSync(uid);
    await CloudPhotoService().deleteAll(uid);
    progress('Removing private quests and memories...');
    await _purge(profile.collection('canonEvents'));
    await _purge(profile.collection('dailyQuests'));
    await _purge(profile.collection('quests'));
    progress('Removing photos and saved login on this device...');
    await _clearLocal(uid, email);
    await OfflinePlan.clear(uid);
    await TimelineImportService.clear(uid);
    progress('Removing profile and authentication account...');
    // Keep a minimal lock/tombstone until a project admin removes it.
    // This avoids the current AuthGate signing out before Auth deletion.
    await profile.set({'deletionPending': true, 'onboardingCompleted': true});
    await user.delete();
  }
}

