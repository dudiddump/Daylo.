import 'package:daylo/screens/shared/google_account_button.dart';
import 'package:daylo/services/local_username_login.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  final bool isRegister;

  const AuthScreen({super.key, required this.isRegister});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final AuthService _authService = AuthService();

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late bool _isRegister;

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _isRegister = widget.isRegister;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // SHOW MESSAGE

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // SWITCH LOGIN & REGISTER

  void switchAuth() {
    if (_isLoading) return;

    _formKey.currentState?.reset();

    setState(() {
      _isRegister = !_isRegister;
      _hidePassword = true;
      _hideConfirmPassword = true;
    });

    _usernameController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
  }

  // VALIDATE USERNAME

  String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username masih kosong nih.';
    }

    if (value.trim().length < 3) {
      return 'Minimal 3 karakter ya.';
    }

    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
      return 'Gunakan huruf, angka, atau underscore.';
    }

    return null;
  }

  // VALIDATE EMAIL

  String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email jangan lupa diisi.';
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'Format email belum sesuai.';
    }

    return null;
  }

  // VALIDATE PASSWORD

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password masih kosong.';
    }

    if (value.length < 8) {
      return 'Minimal 8 karakter ya.';
    }

    return null;
  }

  // VALIDATE CONFIRM PASSWORD

  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi password dulu.';
    }

    if (value != _passwordController.text) {
      return 'Password-nya belum sama nih.';
    }

    return null;
  }

  // LOGIN & REGISTER

  Future<void> submitAuth() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      if (_isRegister) {
        await _authService.register(
          username: _usernameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        await _authService.login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }

      if (!mounted) return;

      // Return to AuthGate.
      // AuthGate determines the next screen.

      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      showMessage(_authService.getErrorMessage(e));
    } catch (e) {
      debugPrint('Authentication error: $e');

      if (!mounted) return;

      showMessage('Something went wrong. Coba lagi ya.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // FORGOT PASSWORD

  Future<void> resetPassword() async {
    if (_isLoading) return;

    final email = _emailController.text.trim();
    final error = validateEmail(email);

    if (error != null) {
      showMessage(error);
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      await _authService.resetPassword(email);

      if (!mounted) return;

      showMessage('Jika email terdaftar, link reset akan dikirim.');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      if (e.code == 'user-not-found') {
        showMessage('Jika email terdaftar, link reset akan dikirim.');
      } else {
        showMessage(_authService.getErrorMessage(e));
      }
    } catch (e) {
      debugPrint('Reset password error: $e');

      if (!mounted) return;

      showMessage('Gagal mengirim link reset password.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // REUSABLE INPUT COMPONENT

  Widget buildInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    required String? Function(String?) validator,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
  }) {
    final typography = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          label,
          style: typography.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          enabled: !_isLoading,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          autocorrect: !obscureText,
          enableSuggestions: !obscureText,

          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 20),
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }

  // MAIN UI

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return PopScope(
      canPop: !_isLoading,

      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: !_isLoading,
        ),

        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),

              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 32),

                child: Form(
                  key: _formKey,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,

                    children: [
                      // LOGO

                      Text(
                        'Daylo.',
                        style: GoogleFonts.sora(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -3,
                          color: colors.primary,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // TITLE
                      Text(
                        _isRegister
                            ? 'Your new era\nstarts here.'
                            : 'Back for\nmore lore?',
                        style: typography.headlineLarge?.copyWith(height: 1.2),
                      ),

                      const SizedBox(height: 12),

                      // SUBTITLE
                      Text(
                        _isRegister
                            ? 'Less scrolling, more living.'
                            : 'Ready for another adventure?',
                        style: typography.bodyMedium,
                      ),

                      const SizedBox(height: 32),

                      // USERNAME
                      if (_isRegister) ...[
                        buildInput(
                          label: 'Username',
                          hint: 'Your main character name',
                          controller: _usernameController,
                          icon: Icons.person_outline,
                          validator: validateUsername,
                        ),

                        const SizedBox(height: 20),
                      ],

                      // EMAIL
                      buildInput(
                        label: _isRegister
                            ? 'Email address'
                            : 'Email or username',
                        hint: _isRegister
                            ? 'you@email.com'
                            : 'you@email.com or @username',
                        controller: _emailController,
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: _isRegister
                            ? validateEmail
                            : LocalUsernameLogin.validateIdentifier,
                      ),

                      const SizedBox(height: 20),

                      // PASSWORD
                      buildInput(
                        label: 'Password',
                        hint: 'Enter your password',
                        controller: _passwordController,
                        icon: Icons.lock_outline,
                        obscureText: _hidePassword,
                        validator: validatePassword,

                        suffixIcon: IconButton(
                          onPressed: _isLoading
                              ? null
                              : () {
                                  setState(() {
                                    _hidePassword = !_hidePassword;
                                  });
                                },

                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                          ),
                        ),
                      ),

                      // CONFIRM PASSWORD
                      if (_isRegister) ...[
                        const SizedBox(height: 20),

                        buildInput(
                          label: 'Confirm password',
                          hint: 'One more time',
                          controller: _confirmPasswordController,
                          icon: Icons.lock_outline,
                          obscureText: _hideConfirmPassword,
                          validator: validateConfirmPassword,

                          suffixIcon: IconButton(
                            onPressed: _isLoading
                                ? null
                                : () {
                                    setState(() {
                                      _hideConfirmPassword =
                                          !_hideConfirmPassword;
                                    });
                                  },

                            icon: Icon(
                              _hideConfirmPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                            ),
                          ),
                        ),
                      ],

                      // FORGOT PASSWORD
                      if (!_isRegister)
                        Align(
                          alignment: Alignment.centerRight,

                          child: TextButton(
                            onPressed: _isLoading ? null : resetPassword,

                            child: const Text('Forgot password?'),
                          ),
                        ),

                      const SizedBox(height: 28),

                      // LOGIN & REGISTER BUTTON
                      ElevatedButton(
                        onPressed: _isLoading ? null : submitAuth,

                        child: _isLoading
                            ? SizedBox(
                                width: 22,
                                height: 22,

                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.primary,
                                ),
                              )
                            : Text(_isRegister ? "Let's go!" : 'Log me in!'),
                      ),

                      const SizedBox(height: 20),

                      // DAYLO_GOOGLE_LOGIN
                      const SizedBox(height: 12),
                      const GoogleAccountButton(),
                      const SizedBox(height: 12),
                      // SWITCH AUTH MODE
                      Wrap(
                        alignment: WrapAlignment.center,

                        crossAxisAlignment: WrapCrossAlignment.center,

                        children: [
                          Text(
                            _isRegister
                                ? 'Already got an account?'
                                : 'New here?',
                            style: typography.bodySmall,
                          ),

                          TextButton(
                            onPressed: _isLoading ? null : switchAuth,

                            child: Text(
                              _isRegister ? 'Log in' : 'Join Daylo.',

                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
