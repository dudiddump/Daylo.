import '../../services/daylo_google_auth.dart';
import '../shared/google_account_button.dart';
import 'delete_account_screen.dart';
import '../../services/local_username_login.dart';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/social_service.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});
  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final _auth = FirebaseAuth.instance;
  late final _social = SocialService();
  late final _visibility = _social.watchMe();
  bool _busy = false;
  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  String _error(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'Current password is incorrect.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return 'Check your internet connection.';
      default:
        return 'Account action failed (${e.code}).';
    }
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) {
        _message(success);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        _message(_error(e));
      }
    } catch (e) {
      if (mounted) {
        _message(
          e is FirebaseException
              ? 'Firestore: ${e.code}'
              : 'Action failed. Try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _changePassword() async {
    if (_busy) {
      return;
    }
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => const _PasswordDialog(),
    );
    if (!mounted || values == null) {
      return;
    }
    await _run(() async {
      final user = _auth.currentUser;
      final email = user?.email;
      if (user == null || email == null) {
        throw StateError('No signed-in email account.');
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: values[0]),
      );
      await user.updatePassword(values[1]);
    }, 'Password updated!');
  }

  Future<void> _resetPassword() async {
    final email = _auth.currentUser?.email;
    if (_busy || email == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send password reset link?'),
        content: Text('Send a reset email to $email?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) {
      return;
    }
    await _run(
      () => _auth.sendPasswordResetEmail(email: email),
      'Reset email sent. Check your inbox and spam folder.',
    );
  }

  Widget _card(Widget child) {
    final c = Theme.of(context).colorScheme;
    final cherry =
        context.watch<ThemeProvider>().currentTheme == DayloTheme.cherryCrush;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cherry
              ? const Color(0xFFD84A73)
              : c.onSurface.withValues(alpha: 0.12),
          width: cherry ? 1.4 : 1,
        ),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Account Settings')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text('Your account.', style: text.headlineLarge),
                  const SizedBox(height: 8),
                  const Text('Your story, your rules.'),
                  const SizedBox(height: 24),
                  _card(
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.email_outlined),
                      title: const Text('Email'),
                      subtitle: Text(user?.email ?? 'Unavailable'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Google account'),
                        const Text(
                          'Connect your existing account without losing your DAYLO data.',
                        ),
                        const SizedBox(height: 8),
                        const GoogleAccountButton(connect: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Security', style: text.headlineSmall),
                  const SizedBox(height: 12),
                  _card(
                    Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.lock_outline),
                          title: const Text('Change password'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap:
                              _busy ||
                                  !DayloGoogleAuth.hasPassword(
                                    _auth.currentUser,
                                  )
                              ? null
                              : _changePassword,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.mail_outline),
                          title: const Text('Send password reset email'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _busy ? null : _resetPassword,
                        ),
                      ],
                    ),
                  ),
                  _card(
                    Column(
                      children: [
                        const ListTile(
                          title: Text('Username login on this device'),
                          subtitle: Text(
                            'Optional: save one username and email locally on this private device. No password is stored. On a new device, use email first.',
                          ),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _run(
                                  LocalUsernameLogin.rememberCurrentUser,
                                  'Username login enabled on this device.',
                                ),
                          child: const Text('Enable / replace saved username'),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _run(
                                  LocalUsernameLogin.forget,
                                  'Saved username removed.',
                                ),
                          child: const Text('Forget saved username'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Privacy', style: text.headlineSmall),
                  const SizedBox(height: 12),
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: _visibility,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _card(
                          const Text(
                            'Could not load privacy settings. Check Firestore Rules.',
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return _card(
                          const Center(child: CircularProgressIndicator()),
                        );
                      }
                      final visible = snapshot.data!.exists;
                      return _card(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Make me discoverable'),
                              subtitle: const Text(
                                'Allow signed-in users to find your name, username and profile picture.',
                              ),
                              value: visible,
                              onChanged: _busy
                                  ? null
                                  : (value) => _run(
                                      value
                                          ? _social.publishProfile
                                          : _social.hideProfile,
                                      value
                                          ? 'Public profile published.'
                                          : 'Profile hidden from search.',
                                    ),
                            ),
                            if (visible)
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _run(
                                        _social.refreshDiscoverableProfile,
                                        'Public profile refreshed.',
                                      ),
                                child: const Text('Refresh public profile'),
                              ),
                            const Text(
                              'Hiding removes you from search and hides your thumbnail. People who know your profile ID can still see your name, username, level and Canon Event count. Private account details and memories stay private.',
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  _card(
                    const Text(
                      'Your memories and original photos sync privately across devices. Only your profile thumbnail is public when discoverable.',
                    ),
                  ),
                  // DAYLO_DELETE_ACCOUNT
                  const SizedBox(height: 24),
                  Text('Danger zone', style: text.headlineSmall),
                  _card(
                    ListTile(
                      leading: Icon(
                        Icons.delete_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: const Text('Delete account'),
                      subtitle: const Text(
                        'Permanently remove your account and private data.',
                      ),
                      onTap: _busy
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const DeleteAccountScreen(),
                              ),
                            ),
                    ),
                  ),
                  if (_busy) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();
  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _key = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Change password'),
    content: SingleChildScrollView(
      child: Form(
        key: _key,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _current,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Current password'),
              validator: (v) =>
                  (v ?? '').isEmpty ? 'Enter your password' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _next,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'New password'),
              validator: (v) => (v ?? '').length < 8
                  ? 'At least 8 characters'
                  : v == _current.text
                  ? 'Choose a different password'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Confirm new password',
              ),
              validator: (v) =>
                  v != _next.text ? 'Passwords do not match' : null,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () {
          if (_key.currentState!.validate()) {
            Navigator.pop(context, [_current.text, _next.text]);
          }
        },
        child: const Text('Save'),
      ),
    ],
  );
}

