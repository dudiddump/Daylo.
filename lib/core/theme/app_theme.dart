import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  static ThemeData buildTheme({
    required Color background,
    required Color surface,
    required Color primary,
    required Color secondary,
    required Color textColor,
    required Color onPrimary,
    Brightness brightness = Brightness.light,
    Color? secondaryContainer,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: primary,
            brightness: brightness,
          ).copyWith(
            primary: primary,
            secondary: secondary,
            secondaryContainer: secondaryContainer,
            onSecondaryContainer: secondaryContainer == null ? null : textColor,
            surface: surface,
            onSurface: textColor,
            onPrimary: onPrimary,
          ),
    );

    return base.copyWith(
      // GLOBAL TYPOGRAPHY
      textTheme: base.textTheme
          .apply(
            fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
            bodyColor: textColor,
            displayColor: textColor,
          )
          .copyWith(
            displayLarge: GoogleFonts.sora(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
            headlineLarge: GoogleFonts.sora(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
            headlineMedium: GoogleFonts.sora(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
            headlineSmall: GoogleFonts.sora(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
            titleLarge: GoogleFonts.sora(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
            titleMedium: GoogleFonts.sora(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
            titleSmall: GoogleFonts.sora(fontSize: 13, fontWeight: FontWeight.w600, color: textColor),
            labelLarge: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: textColor),
            labelMedium: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: textColor),
            bodyLarge: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: textColor,
            ),
            bodyMedium: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: textColor,
            ),
            bodySmall: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: textColor,
            ),
          ),

      // APP BAR
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textColor,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.sora(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),

      // PRIMARY BUTTON
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),

      // SECONDARY BUTTON
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textColor,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: textColor, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),

      // INPUT FIELD
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
    );
  }

  // MONOCHROME
  static ThemeData get monochrome => buildTheme(
    background: AppColors.monoCream,
    surface: AppColors.monoWhite,
    primary: AppColors.monoBlack,
    secondary: AppColors.monoBeige,
    textColor: AppColors.monoBlack,
    onPrimary: AppColors.monoWhite,
  );

  // CHERRY CRUSH
  static ThemeData get cherryCrush => buildTheme(
    background: AppColors.cherryCream,
    surface: const Color(0xFFFFF7FA),
    primary: AppColors.cherryBerry,
    secondary: AppColors.cherryRed,
    secondaryContainer: AppColors.cherryBlush,
    textColor: AppColors.cherryBerry,
    onPrimary: Colors.white,
  );

  // AFTER HOURS
  static ThemeData get afterHours => buildTheme(
    background: AppColors.neonNavy,
    surface: const Color(0xFF1B2335),
    primary: AppColors.neonBlue,
    secondary: AppColors.neonRed,
    secondaryContainer: const Color(0xFF411D2A),
    textColor: AppColors.neonWhite,
    onPrimary: AppColors.neonBlack,
    brightness: Brightness.dark,
  );
}

