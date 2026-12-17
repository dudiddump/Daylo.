import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/daylo_google_auth.dart';

// Keep the existing AuthGate unmounted until a Google profile is ready.
class GoogleProfileGate extends StatefulWidget {
  final Widget child;
  const GoogleProfileGate({super.key, required this.child});
  @override
  State<GoogleProfileGate> createState() => _GoogleProfileGateState();
}

class _GoogleProfileGateState extends State<GoogleProfileGate> {
  final _auth = FirebaseAuth.instance;
  late final _stream = _auth.authStateChanges();
  String? _checkedUid;
  Future<void>? _setup;

  Future<void> _ensure(User user) async {
    final db = FirebaseFirestore.instance;
    final ref = db.collection('users').doc(user.uid);
    final existing = await ref.get(const GetOptions(source: Source.server));
    if (existing.exists) {
      return;
    }
    if (DayloGoogleAuth.hasPassword(user)) {
      throw StateError('Existing account profile is missing. Contact support.');
    }
    final name = user.displayName?.trim() ?? '';
    final username =
        'daylo_${user.uid.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '')}';
    final safeUsername = username.length > 80
        ? username.substring(0, 80)
        : username;
    if (_auth.currentUser?.uid != user.uid) {
      throw StateError('Account changed.');
    }
    await user.updateDisplayName(safeUsername);
    await db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (snapshot.exists) {
        return;
      }
      tx.set(ref, <String, dynamic>{
        'uid': user.uid,
        'username': safeUsername,
        'email': user.email ?? '',
        'fullName': name.isEmpty ? safeUsername : name,
        'theme': 'monochrome',
        'lorePoints': 0,
        'level': 1,
        'streak': 0,
        'onboardingCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: _stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Scaffold(
          body: Center(child: Text('Unable to load your session.')),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      if (user == null || !DayloGoogleAuth.hasGoogle(user)) {
        _checkedUid = null;
        _setup = null;
        return widget.child;
      }
      if (_checkedUid != user.uid || _setup == null) {
        _checkedUid = user.uid;
        _setup = _ensure(user);
      }
      return FutureBuilder<void>(
        future: _setup,
        builder: (context, state) {
          if (state.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (state.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Could not prepare your Google profile. Check the connection and Firestore Rules.',
                      ),
                      TextButton(
                        onPressed: () => setState(() => _setup = _ensure(user)),
                        child: const Text('Retry'),
                      ),
                      TextButton(
                        onPressed: () async {
                          await _auth.signOut();
                        },
                        child: const Text('Log out'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return widget.child;
        },
      );
    },
  );
}
