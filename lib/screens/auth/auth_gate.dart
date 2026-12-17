import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/auth_service.dart';
import '../home/home_screen.dart';
import '../onboarding/onboarding_screen.dart';
import 'welcome_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),

      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Unable to check login session.')),
          );
        }

        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        final user = authSnapshot.data;

        if (user == null) {
          return const WelcomeScreen();
        }

        return UserProfileGate(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

class UserProfileGate extends StatefulWidget {
  final String uid;

  const UserProfileGate({super.key, required this.uid});

  @override
  State<UserProfileGate> createState() => _UserProfileGateState();
}

class _UserProfileGateState extends State<UserProfileGate> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _profileStream;

  @override
  void initState() {
    super.initState();

    _profileStream = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profileStream,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    const Text('Gagal memuat profil.'),

                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: () async {
                        await AuthService().logout();
                      },

                      child: const Text('Log out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return MissingProfileScreen(uid: widget.uid);
        }

        final data = snapshot.data!.data();

        final onboardingCompleted = data?['onboardingCompleted'] == true;

        if (!onboardingCompleted) {
          return const OnboardingScreen();
        }

        return const HomeScreen();
      },
    );
  }
}

class MissingProfileScreen extends StatelessWidget {
  final String uid;

  const MissingProfileScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Text('Profil belum tersedia.'),

              const SizedBox(height: 12),

              const Text(
                'Jika baru register, profil akan segera dimuat '
                'setelah penyimpanan berhasil.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: () async {
                  await AuthService().logout();
                },

                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
