import 'package:flutter/material.dart';
{{#is_getx}}
import 'package:get/get.dart';
{{/is_getx}}
import 'package:{{package_name}}/common/core/theme/theme_controller.dart';
import 'package:{{package_name}}/common/resources/multimedia_resources/app_icons.dart';

class ThemeSwitchIcon extends StatelessWidget {
  const ThemeSwitchIcon({super.key});

  @override
  Widget build(BuildContext context) {
{{#is_getx}}
    return Obx(() {
      final isDark = ThemeController.isDarkMode;
      return IconButton(
        icon: Icon(
          isDark ? AppIcons.lightMode : AppIcons.darkMode,
          color: Theme.of(context).iconTheme.color,
        ),
        onPressed: () {
          ThemeController.toggleTheme();
          Get.changeThemeMode(ThemeController.currentTheme.value);
        },
        tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      );
    });
{{/is_getx}}
{{^is_getx}}
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.currentTheme,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;
        return IconButton(
          icon: Icon(
            isDark ? AppIcons.lightMode : AppIcons.darkMode,
            color: Theme.of(context).iconTheme.color,
          ),
          onPressed: ThemeController.toggleTheme,
          tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
        );
      },
    );
{{/is_getx}}
  }
}
