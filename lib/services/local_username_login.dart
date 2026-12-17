import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalUsernameLogin {
  static const _usernameKey = 'daylo_local_login_username';
  static const _emailKey = 'daylo_local_login_email';
  static String _normalize(String value) =>
      value.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();

  static String? validateIdentifier(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Enter your email or username.';
    }
    if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text) ||
        RegExp(r'^@?[a-zA-Z0-9_]{3,80}$').hasMatch(text)) {
      return null;
    }
    return 'Enter a valid email or username.';
  }

  static Future<String> resolveEmail(String value) async {
    final text = value.trim();
    if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return text;
    }
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_emailKey);
    if (email == null || prefs.getString(_usernameKey) != _normalize(text)) {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Use your email first, then enable username login in Account Settings on this device.',
      );
    }
    return email;
  }

  static Future<void> rememberCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      throw StateError('Sign in with email first.');
    }
    final data =
        (await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get())
            .data();
    final name = _normalize(data?['username']?.toString() ?? '');
    if (!RegExp(r'^[a-z0-9_]{3,80}$').hasMatch(name)) {
      throw StateError('Username unavailable.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_usernameKey);
    if (!await prefs.setString(_emailKey, user.email!)) {
      throw StateError('Could not save local login.');
    }
    if (!await prefs.setString(_usernameKey, name)) {
      await prefs.remove(_emailKey);
      throw StateError('Could not save local login.');
    }
  }

  static Future<void> forget() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_usernameKey);
    await prefs.remove(_emailKey);
  }
}
