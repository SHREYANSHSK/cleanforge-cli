import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_sizes.dart';

class RElevatedButtonTheme {
  RElevatedButtonTheme._();

  /* -- Light Theme -- */
  static final lightElevatedButtonTheme = ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.black,
      padding: EdgeInsets.symmetric(
        vertical: AppSizes.lg,
        horizontal: AppSizes.xxl,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      ),
      elevation: 2,
      shadowColor: AppColors.primaryLight,
      surfaceTintColor: AppColors.primary,
    ),
  );

  /* -- Dark Theme -- */
  static final darkElevatedButtonTheme = ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      elevation: 2,
      shadowColor: AppColors.primaryDark,
      foregroundColor: AppColors.white,
      backgroundColor: AppColors.primary,
      disabledForegroundColor: AppColors.mutedLight,
      disabledBackgroundColor: AppColors.overlayDark,
      side: const BorderSide(color: AppColors.primary),
      padding: EdgeInsets.symmetric(
        vertical: AppSizes.lg,
        horizontal: AppSizes.xxl,
      ),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusSm)),
      surfaceTintColor: AppColors.primary,
    ),
  );
}
