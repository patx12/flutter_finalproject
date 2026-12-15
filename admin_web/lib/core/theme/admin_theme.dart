import 'package:flutter/material.dart';

class AdminTheme {
  static const Color orange = Color(0xFFFF6D00);
  static const Color orangeLight = Color(0xFFFF9E40);
  static const Color darkBg = Color(0xFF0F0F0F);
  static const Color darkCard = Color(0xFF1A1A1A);
  static const Color line = Color(0xFF2E2E2E);
  static const Color text = Color(0xFFEEEEEE);
  static const Color muted = Color(0xFF888888);
  static const Color red = Color(0xFFFF5252);
  static const Color green = Color(0xFF69F0AE);

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: orange,
    scaffoldBackgroundColor: darkBg,
    cardTheme: CardThemeData(
      color: darkCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
    ),
    colorScheme: const ColorScheme.dark(
      primary: orange,
      secondary: orangeLight,
      surface: darkCard,
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        color: text,
        fontWeight: FontWeight.bold,
        fontSize: 24,
      ),
      titleMedium: TextStyle(color: text, fontWeight: FontWeight.w600),
      bodyMedium: TextStyle(color: muted),
    ),
  );
}
