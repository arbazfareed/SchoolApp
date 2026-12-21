import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_system/config/theme.dart';
import 'package:school_system/core/theme_service.dart';
import 'package:school_system/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('App theme system', () {
    test('light and dark themes expose readable shared surfaces', () {
      final light = AppTheme.lightTheme;
      final dark = AppTheme.darkTheme;

      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.colorScheme.onSurface, isNot(light.scaffoldBackgroundColor));
      expect(dark.colorScheme.onSurface, isNot(dark.scaffoldBackgroundColor));
      expect(light.bottomNavigationBarTheme.selectedItemColor,
          light.colorScheme.primary);
      expect(dark.bottomNavigationBarTheme.selectedItemColor,
          dark.colorScheme.primary);
      expect(light.elevatedButtonTheme.style, isNotNull);
      expect(dark.elevatedButtonTheme.style, isNotNull);
    });

    test('theme choice is saved and restored', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ThemeService();

      expect(await service.loadThemeMode(), ThemeMode.system);

      await service.saveThemeMode(ThemeMode.dark);
      expect(await service.loadThemeMode(), ThemeMode.dark);

      await service.saveThemeMode(ThemeMode.light);
      expect(await service.loadThemeMode(), ThemeMode.light);
    });

    test('ThemeBloc broadcasts a changed mode for the app shell', () async {
      SharedPreferences.setMockInitialValues({});
      final bloc = ThemeBloc(
        initialTheme: ThemeMode.system,
        themeService: ThemeService(),
      );

      final nextState = bloc.stream.first;
      bloc.add(ToggleTheme(ThemeMode.dark));

      expect((await nextState).themeMode, ThemeMode.dark);
      await bloc.close();
    });
  });
}
