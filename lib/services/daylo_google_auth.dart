import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

class DayloGoogleAuth {
  static final _auth = FirebaseAuth.instance;
  static Future<void>? _initialization;
  static bool hasGoogle(User? user) =>
      user?.providerData.any((p) => p.providerId == 'google.com') ?? false;
  static bool hasPassword(User? user) =>
      user?.providerData.any((p) => p.providerId == 'password') ?? false;
  static GoogleAuthProvider _provider() =>
      GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});

  static Future<AuthCredential> _nativeCredential() async {
    final google = GoogleSignIn.instance;
    await (_initialization ??= google.initialize());
    // Select the desired account again, rather than silently reusing a previous one.
    await google.signOut();
    final account = await google.authenticate();
    final token = account.authentication.idToken;
    if (token == null) {
      throw FirebaseAuthException(code: 'missing-google-token');
    }
    return GoogleAuthProvider.credential(idToken: token);
  }

  static Future<void> signIn() async {
    if (_auth.currentUser != null) {
      return;
    }
    if (kIsWeb) {
      await _auth.signInWithPopup(_provider());
    } else {
      await _auth.signInWithCredential(await _nativeCredential());
    }
  }

  static Future<void> connect() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in first.');
    }
    if (hasGoogle(user)) {
      return;
    }
    if (kIsWeb) {
      await user.linkWithPopup(_provider());
    } else {
      final credential = await _nativeCredential();
      await user.linkWithCredential(credential);
    }
    await user.reload();
  }

  static Future<void> reauthenticateGoogle(User user) async {
    if (kIsWeb) {
      await user.reauthenticateWithPopup(_provider());
    } else {
      await user.reauthenticateWithCredential(await _nativeCredential());
    }
  }
}
