import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_sizes.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_text_styles.dart';

class ROutlinedButtonTheme {
  ROutlinedButtonTheme._();

  /* -- Light Theme -- */
  static final lightOutlinedButtonTheme = OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      elevation: 0,
      foregroundColor: AppColors.surfaceDark,
      side: const BorderSide(color: AppColors.primary),
      textStyle: AppTextStyles.titleMedium,
      padding: EdgeInsets.symmetric(
          vertical: AppSizes.xl, horizontal: AppSizes.xl),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
    ),
  );

  /* -- Dark Theme -- */
  static final darkOutlinedButtonTheme = OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.white,
      side: const BorderSide(color: AppColors.black),
      textStyle: AppTextStyles.titleMedium,
      padding: EdgeInsets.symmetric(
          vertical: AppSizes.xl, horizontal: AppSizes.xl),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
    ),
  );
}
