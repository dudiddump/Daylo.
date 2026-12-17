import 'screens/shared/google_profile_gate.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final themeProvider = ThemeProvider();
  await themeProvider.loadTheme();

  runApp(
    ChangeNotifierProvider.value(value: themeProvider, child: const DayloApp()),
  );
}

class DayloApp extends StatelessWidget {
  const DayloApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'Daylo.',
      debugShowCheckedModeBanner: false,
      theme: themeProvider.theme,
      home: const GoogleProfileGate(child: AuthGate()),
    );
  }
}
