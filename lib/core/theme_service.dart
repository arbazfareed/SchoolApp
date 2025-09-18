import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service class to handle saving and loading theme mode (light/dark/system).
/// Purpose: Keep user's theme choice persistent even after app restart.
class ThemeService {
  // Key used to store/retrieve theme mode value from SharedPreferences
  static const String _themeKey = "theme_mode";

  /// Save the current theme mode
  /// - Converts ThemeMode (enum) into an integer (its index)
  /// - Stores that integer in SharedPreferences under `_themeKey`
  /// Example:
  ///   ThemeMode.system → 0
  ///   ThemeMode.light  → 1
  ///   ThemeMode.dark   → 2
  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeKey, mode.index);
  }

  /// Load the saved theme mode
  /// - Reads the stored integer from SharedPreferences
  /// - Converts it back to ThemeMode (using ThemeMode.values[index])
  /// - If nothing is saved, return default ThemeMode.system
  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(_themeKey);

    if (index != null && index >= 0 && index < ThemeMode.values.length) {
      // Convert saved int back to ThemeMode
      return ThemeMode.values[index];
    }

    // If no saved value → fallback to system default
    return ThemeMode.system;
  }
}
