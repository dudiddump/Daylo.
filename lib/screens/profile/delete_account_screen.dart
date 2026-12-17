import '../../services/daylo_google_auth.dart';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/account_deletion_service.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});
  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String _status = '';
  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void update(String text) {
    if (mounted) {
      setState(() => _status = text);
    }
  }

  Future<void> remove() async {
    if (_busy) {
      return;
    }
    if (_confirm.text.trim() != 'DELETE' ||
        (DayloGoogleAuth.hasPassword(FirebaseAuth.instance.currentUser) &&
            _password.text.isEmpty)) {
      update('Verify your identity and type DELETE to continue.');
      return;
    }
    setState(() => _busy = true);
    try {
      await AccountDeletionService().deleteAccount(_password.text, update);
      if (!mounted) {
        return;
      }
      _password.clear();
      _confirm.clear();
      setState(() => _busy = false);
      // Wait until PopScope rebuilds before leaving the protected route.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      });
    } on FirebaseAuthException catch (e) {
      update(
        'Authentication: ${e.code}. If cleanup started, verify your identity and retry.',
      );
    } catch (_) {
      update(
        'Deletion incomplete. Your account may be locked for cleanup. Retry here with your sign-in method.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Delete your account?',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 16),
                const Text(
                  'This permanently removes your sign-in account, private profile, quests, memories, friendships and public avatar. Local photos and saved login are removed on this device only.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Unfinished shared plans are cancelled. Shared plan records, including participant IDs and activity details, remain available to other participants. A minimal deletion lock remains until a project admin removes it. This action cannot be undone.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Use a stable internet connection. If cleanup fails after the account is locked, return here and retry. Do not create a replacement account until cleanup is complete.',
                ),
                const SizedBox(height: 20),
                if (DayloGoogleAuth.hasPassword(
                  FirebaseAuth.instance.currentUser,
                ))
                  TextField(
                    controller: _password,
                    enabled: !_busy,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      labelText: 'Current password',
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirm,
                  enabled: !_busy,
                  decoration: const InputDecoration(
                    labelText: 'Type DELETE to confirm',
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _busy ? null : remove,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                    foregroundColor: Theme.of(context).colorScheme.onError,
                  ),
                  child: const Text('Permanently delete account'),
                ),
                if (_busy) const LinearProgressIndicator(),
                if (_status.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(_status),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
