import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_sizes.dart';

class RChipTheme {
  RChipTheme._();

  static ChipThemeData lightChipTheme = ChipThemeData(
    backgroundColor: AppColors.primaryLight,
    selectedColor: AppColors.primary,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      side: BorderSide(color: AppColors.primary, width: AppSizes.borderThin),
    ),
    deleteIconColor: AppColors.black,
    padding: EdgeInsets.symmetric(
      horizontal: AppSizes.md,
      vertical: AppSizes.sm,
    ),
    side: const BorderSide(color: AppColors.primary),
    checkmarkColor: AppColors.white,
  );

  static ChipThemeData darkChipTheme = ChipThemeData(
    disabledColor: AppColors.overlayDark,
    backgroundColor: AppColors.surfaceElevated,
    selectedColor: AppColors.primary,
    padding: EdgeInsets.symmetric(
      horizontal: AppSizes.md,
      vertical: AppSizes.sm,
    ),
    checkmarkColor: AppColors.black,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      side: BorderSide(color: AppColors.primary, width: AppSizes.borderThin),
    ),
    side: const BorderSide(color: AppColors.primary),
  );
}
