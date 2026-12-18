import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'auth_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void openAuth(BuildContext context, bool isRegister) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AuthScreen(isRegister: isRegister)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 32,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // WELCOME LABEL
                            Align(
                              alignment: Alignment.center,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.secondary,
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  'WELCOME TO YOUR OFFLINE ERA',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1,
                                    color: colors.secondary.computeLuminance() > .45
                                        ? Colors.black
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),

                            const Spacer(flex: 2),

                            // LOGO
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Daylo.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.sora(
                                  fontSize: 76,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -5,
                                  height: 1,
                                  color: colors.primary,
                                ),
                              ),
                            ),

                            const SizedBox(height: 28),

                            // TAGLINE
                            Text(
                              'Stop scrolling.\nGo strolling.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.sora(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1,
                                height: 1.25,
                                color: colors.onSurface,
                              ),
                            ),

                            const SizedBox(height: 20),

                            // DESCRIPTION
                            Text(
                              'Make time for life beyond the screen.\n'
                              'One little adventure at a time.',
                              textAlign: TextAlign.center,
                              style: typography.bodyMedium?.copyWith(
                                height: 1.7,
                                color: colors.onSurface,
                              ),
                            ),

                            const Spacer(flex: 3),

                            // REGISTER BUTTON
                            ElevatedButton(
                              onPressed: () {
                                openAuth(context, true);
                              },
                              child: const Text("I'm in!"),
                            ),

                            const SizedBox(height: 12),

                            // LOGIN BUTTON
                            OutlinedButton(
                              onPressed: () {
                                openAuth(context, false);
                              },
                              child: const Text(
                                'Already got an account? Log in',
                              ),
                            ),

                            const SizedBox(height: 30),

                            // FOOTER
                            Text(
                              'EXPLORE  •  PLAY  •  CONNECT',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.sora(
                                fontSize: 9,
                                letterSpacing: 1.8,
                                fontWeight: FontWeight.w500,
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
