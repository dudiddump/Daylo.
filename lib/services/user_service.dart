import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User belum login.');
    }

    return user.uid;
  }

  // GET USER PROFILE

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUserProfile() {
    return _firestore.collection('users').doc(uid).snapshots();
  }

  // GET LOCAL AVATAR

  Future<Uint8List?> getProfilePicture() async {
    final prefs = await SharedPreferences.getInstance();

    final encodedImage = prefs.getString('daylo_avatar_$uid');

    if (encodedImage == null) return null;

    try {
      return base64Decode(encodedImage);
    } catch (_) {
      return null;
    }
  }

  // UPDATE THEME

  Future<void> updateTheme(String theme) async {
    await _firestore.collection('users').doc(uid).update({
      'theme': theme,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
