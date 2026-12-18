import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';

class RDrawerTheme {
  RDrawerTheme._();

  static DrawerThemeData lightDrawerTheme = const DrawerThemeData(
    elevation: 2,
    shadowColor: AppColors.primaryLight,
    backgroundColor: AppColors.white,
    surfaceTintColor: AppColors.primary,
    scrimColor: AppColors.overlayDark,
  );

  static DrawerThemeData darkDrawerTheme = DrawerThemeData(
    elevation: 2,
    backgroundColor: AppColors.surfaceElevated,
    surfaceTintColor: AppColors.primary,
    scrimColor: AppColors.black.withOpacity(0.7),
  );
}
