import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';

enum DayloTheme { monochrome, cherryCrush, afterHours }

class ThemeProvider extends ChangeNotifier {
  DayloTheme _currentTheme = DayloTheme.monochrome;

  DayloTheme get currentTheme => _currentTheme;

  ThemeData get theme {
    switch (_currentTheme) {
      case DayloTheme.monochrome:
        return AppTheme.monochrome;

      case DayloTheme.cherryCrush:
        return AppTheme.cherryCrush;

      case DayloTheme.afterHours:
        return AppTheme.afterHours;
    }
  }

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString('daylo_theme');

    _currentTheme = DayloTheme.values.firstWhere(
      (theme) => theme.name == savedTheme,
      orElse: () => DayloTheme.monochrome,
    );

    notifyListeners();
  }

  Future<void> changeTheme(DayloTheme newTheme) async {
    _currentTheme = newTheme;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('daylo_theme', newTheme.name);
  }
}
