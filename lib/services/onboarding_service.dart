import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OnboardingService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? detectGeneration(DateTime? birthday) {
    if (birthday == null) return null;

    final year = birthday.year;

    if (year >= 2025) return 'Gen Beta';
    if (year >= 2013) return 'Gen Alpha';
    if (year >= 1997) return 'Gen Z';
    if (year >= 1981) return 'Millennial';
    if (year >= 1965) return 'Gen X';
    if (year >= 1946) return 'Baby Boomer';

    return 'Silent Generation or earlier';
  }

  Future<void> completeOnboarding({
    required String fullName,
    required DateTime? birthday,
    required String? pronouns,
    required String? gender,
    required String theme,
    required List<String> vibes,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User belum login.');
    }

    if (fullName.trim().isEmpty) {
      throw ArgumentError('Nama wajib diisi.');
    }

    if (vibes.isEmpty) {
      throw ArgumentError('Pilih minimal satu vibe.');
    }

    await _firestore.collection('users').doc(user.uid).update({
      'fullName': fullName.trim(),

      'birthday': birthday == null
          ? null
          : '${birthday.year.toString().padLeft(4, '0')}-'
                '${birthday.month.toString().padLeft(2, '0')}-'
                '${birthday.day.toString().padLeft(2, '0')}',

      'generation': detectGeneration(birthday),
      'pronouns': pronouns,
      'gender': gender,

      'theme': theme,
      'vibePreferences': vibes,

      'budgetPreference': FieldValue.delete(),

      'onboardingCompleted': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
