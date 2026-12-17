import 'package:flutter_test/flutter_test.dart';
import 'package:daylo/providers/theme_provider.dart';

void main() {
  test('Monochrome is the default theme', () {
    final themeProvider = ThemeProvider();

    expect(
      themeProvider.currentTheme,
      DayloTheme.monochrome,
    );

    themeProvider.dispose();
  });
}