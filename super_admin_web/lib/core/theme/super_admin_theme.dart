import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SuperAdminTheme {
  // Match the admin portal so both consoles share the OrangeCrush identity.
  static const Color primary = Color(0xFFFF6D00);
  static const Color accent = Color(0xFFFF9E40);
  static const Color darkBg = Color(0xFF0F0F0F);
  static const Color darkCard = Color(0xFF1A1A1A);
  static const Color line = Color(0xFF2E2E2E);
  static const Color text = Color(0xFFEEEEEE);
  static const Color muted = Color(0xFF888888);
  static const Color red = Color(0xFFFF5252);
  static const Color green = Color(0xFF69F0AE);

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: primary,
    scaffoldBackgroundColor: darkBg,
    fontFamily: GoogleFonts.outfit().fontFamily,
    cardTheme: CardThemeData(
      color: darkCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
      elevation: 0,
    ),
    colorScheme: const ColorScheme.dark(
      primary: primary,
      secondary: accent,
      surface: darkCard,
      error: red,
    ),
    textTheme: TextTheme(
      headlineLarge: GoogleFonts.outfit(
        color: text,
        fontWeight: FontWeight.bold,
        fontSize: 32,
      ),
      headlineMedium: GoogleFonts.outfit(
        color: text,
        fontWeight: FontWeight.bold,
        fontSize: 24,
      ),
      titleLarge: GoogleFonts.outfit(
        color: text,
        fontWeight: FontWeight.w600,
        fontSize: 18,
      ),
      bodyMedium: GoogleFonts.outfit(color: muted, fontSize: 14),
      labelSmall: GoogleFonts.outfit(
        color: muted,
        fontSize: 10,
        fontWeight: FontWeight.bold,
        letterSpacing: 1,
      ),
    ),
  );
}
