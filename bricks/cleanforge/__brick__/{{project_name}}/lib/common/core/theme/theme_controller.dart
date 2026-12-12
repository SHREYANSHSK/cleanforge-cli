import 'package:flutter/material.dart';
{{#is_getx}}
import 'package:get/get.dart';
{{/is_getx}}
{{#has_local_storage}}
import 'package:{{package_name}}/common/resources/storage_resources/local_client.dart';
import 'package:{{package_name}}/common/resources/storage_resources/local_keys.dart';
{{/has_local_storage}}

{{#is_getx}}
class ThemeController extends GetxController {
  static final Rx<ThemeMode> currentTheme = ThemeMode.system.obs;

  @override
  void onInit() {
    super.onInit();
    loadThemeFromStorage();
  }

  static Future<void> loadThemeFromStorage() async {
{{#has_local_storage}}
    try {
      final savedTheme = await LocalClient.getValue<String>(
        key: LocalKeys.themePreferenceKey,
      );
      if (savedTheme != null) {
        currentTheme.value = switch (savedTheme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
      }
    } catch (_) {
      currentTheme.value = ThemeMode.system;
    }
{{/has_local_storage}}
  }

{{#has_local_storage}}
  static Future<void> _saveThemeToStorage(ThemeMode theme) async {
    final themeString = switch (theme) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await LocalClient.saveValue(
      key: LocalKeys.themePreferenceKey,
      value: themeString,
    );
  }
{{/has_local_storage}}

  static Future<void> toggleTheme() async {
    final newTheme = currentTheme.value == ThemeMode.light
        ? ThemeMode.dark
        : ThemeMode.light;
    currentTheme.value = newTheme;
{{#has_local_storage}}
    await _saveThemeToStorage(newTheme);
{{/has_local_storage}}
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    currentTheme.value = mode;
{{#has_local_storage}}
    await _saveThemeToStorage(mode);
{{/has_local_storage}}
  }

  static bool get isDarkMode => currentTheme.value == ThemeMode.dark;
  static bool get isLightMode => currentTheme.value == ThemeMode.light;
  static bool get isSystemMode => currentTheme.value == ThemeMode.system;
}
{{/is_getx}}
{{^is_getx}}
class ThemeController {
  ThemeController._();

  static final ValueNotifier<ThemeMode> currentTheme =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> loadThemeFromStorage() async {
{{#has_local_storage}}
    try {
      final savedTheme = await LocalClient.getValue<String>(
        key: LocalKeys.themePreferenceKey,
      );
      if (savedTheme != null) {
        currentTheme.value = switch (savedTheme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
      }
    } catch (_) {
      currentTheme.value = ThemeMode.system;
    }
{{/has_local_storage}}
  }

{{#has_local_storage}}
  static Future<void> _saveThemeToStorage(ThemeMode theme) async {
    final themeString = switch (theme) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await LocalClient.saveValue(
      key: LocalKeys.themePreferenceKey,
      value: themeString,
    );
  }
{{/has_local_storage}}

  static Future<void> toggleTheme() async {
    final newTheme = currentTheme.value == ThemeMode.light
        ? ThemeMode.dark
        : ThemeMode.light;
    currentTheme.value = newTheme;
{{#has_local_storage}}
    await _saveThemeToStorage(newTheme);
{{/has_local_storage}}
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    currentTheme.value = mode;
{{#has_local_storage}}
    await _saveThemeToStorage(mode);
{{/has_local_storage}}
  }

  static bool get isDarkMode => currentTheme.value == ThemeMode.dark;
  static bool get isLightMode => currentTheme.value == ThemeMode.light;
  static bool get isSystemMode => currentTheme.value == ThemeMode.system;
}
{{/is_getx}}
