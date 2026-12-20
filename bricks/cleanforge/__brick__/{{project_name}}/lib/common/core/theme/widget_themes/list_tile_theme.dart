import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';

class RListTileTheme {
  RListTileTheme._();

  /// Theme configuration for ListTile in light mode.
  static const ListTileThemeData lightListTileTheme = ListTileThemeData(
    tileColor: AppColors.white,
    iconColor: AppColors.black,
    textColor: AppColors.black,
    selectedColor: AppColors.primaryDark,
    selectedTileColor: AppColors.primaryLight,
  );

  /// Theme configuration for ListTile in dark mode.
  static const ListTileThemeData darkListTileTheme = ListTileThemeData(
    tileColor: AppColors.cardBackground,
    iconColor: AppColors.white,
    textColor: AppColors.white,
    selectedColor: AppColors.primary,
    selectedTileColor: AppColors.primaryDark,
  );
}
