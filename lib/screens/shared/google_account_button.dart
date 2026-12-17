import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/daylo_google_auth.dart';

class GoogleAccountButton extends StatefulWidget {
  final bool connect;
  const GoogleAccountButton({super.key, this.connect = false});
  @override
  State<GoogleAccountButton> createState() => _GoogleAccountButtonState();
}

class _GoogleAccountButtonState extends State<GoogleAccountButton> {
  bool _busy = false;
  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      if (widget.connect) {
        await DayloGoogleAuth.connect();
      } else {
        await DayloGoogleAuth.signIn();
      }
      if (mounted &&
          !widget.connect &&
          FirebaseAuth.instance.currentUser != null) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      if (mounted && widget.connect) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google account connected.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        final message =
            e.code == 'credential-already-in-use' ||
                e.code == 'account-exists-with-different-credential'
            ? 'This Google account belongs to another sign-in. Use your existing DAYLO login first.'
            : 'Google sign-in: ${e.code}';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Google sign-in cancelled or unavailable. Check Firebase setup.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final linked =
        widget.connect &&
        DayloGoogleAuth.hasGoogle(FirebaseAuth.instance.currentUser);
    return OutlinedButton.icon(
      onPressed: _busy || linked ? null : _run,
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              linked
                  ? Icons.check_circle_outline
                  : Icons.account_circle_outlined,
            ),
      label: Text(
        linked
            ? 'Google account connected'
            : widget.connect
            ? 'Connect Google account'
            : 'Continue with Google',
      ),
    );
  }
}
