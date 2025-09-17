import 'package:flutter/material.dart';

class AppTheme {
  // Primary brand color
  static const Color primaryColor = Color(0xFF1173d4);

  // Light theme
  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: const Color(0xFFF8FAFC), // slate-50
    fontFamily: 'Inter',
    colorScheme: ColorScheme.light(
      primary: primaryColor,
      secondary: const Color(0xFF64748B), // slate-500
    ),
  );

  // Dark theme
  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: const Color(0xFF0F172A), // slate-900
    fontFamily: 'Inter',
    colorScheme: ColorScheme.dark(
      primary: primaryColor,
      secondary: const Color(0xFFCBD5E1), // slate-300
    ),
  );
}
