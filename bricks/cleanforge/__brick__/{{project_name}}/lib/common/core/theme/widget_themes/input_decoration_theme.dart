import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_sizes.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_text_styles.dart';

class RTextFormFieldTheme {
  RTextFormFieldTheme._();

  static InputDecorationTheme lightInputDecorationTheme = InputDecorationTheme(
    errorMaxLines: 3,
    filled: true,
    fillColor: AppColors.white,

    // Icon colors
    prefixIconColor: AppColors.primary,
    suffixIconColor: AppColors.primary,

    // Text styles
    hintStyle: AppTextStyles.bodyLarge.copyWith(
      color: AppColors.surfaceDark,
    ),
    labelStyle: AppTextStyles.labelSmall.copyWith(
      color: AppColors.surfaceDark,
    ),
    floatingLabelStyle: AppTextStyles.labelSmall.copyWith(
      color: AppColors.primary,
    ),
    errorStyle: AppTextStyles.bodySmall.copyWith(
      color: AppColors.red,
      height: 1.2,
    ),
    helperStyle: AppTextStyles.bodySmall.copyWith(
      color: AppColors.borderDark,
    ),

    // Content padding
    contentPadding: EdgeInsets.symmetric(
      horizontal: AppSizes.lg,
      vertical: AppSizes.lg,
    ),

    // Borders
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.primary, width: AppSizes.borderThin),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.primary, width: AppSizes.borderThin),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.blue, width: AppSizes.borderThick),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: const BorderSide(color: AppColors.red),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.red, width: AppSizes.borderThick),
    ),
  );

  static InputDecorationTheme darkInputDecorationTheme = InputDecorationTheme(
    errorMaxLines: 3,
    filled: true,
    fillColor: AppColors.surfaceElevated,

    // Icon colors
    prefixIconColor: AppColors.primary,
    suffixIconColor: AppColors.primary,

    // Text styles
    hintStyle: AppTextStyles.bodyLarge.copyWith(
      color: AppColors.mutedLight,
    ),
    labelStyle: AppTextStyles.labelSmall.copyWith(
      color: AppColors.mutedLight,
    ),
    floatingLabelStyle: AppTextStyles.labelSmall.copyWith(
      color: AppColors.primary,
    ),
    errorStyle: AppTextStyles.bodySmall.copyWith(
      color: AppColors.red,
      height: 1.2,
    ),
    helperStyle: AppTextStyles.bodySmall.copyWith(
      color: AppColors.mutedLight,
    ),

    // Content padding
    contentPadding: EdgeInsets.symmetric(
      horizontal: AppSizes.lg,
      vertical: AppSizes.md,
    ),

    // Borders
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.primary, width: AppSizes.borderThin),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.primary, width: AppSizes.borderThin),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.primary, width: AppSizes.borderThick),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.red, width: AppSizes.borderThin),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.red, width: AppSizes.borderThick),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.mutedLight, width: AppSizes.borderThin),
    ),
  );

  // Custom theme for specific use cases
  static InputDecorationTheme searchFieldTheme = InputDecorationTheme(
    filled: true,
    fillColor: AppColors.surfaceElevated,
    hintStyle: AppTextStyles.bodyMedium.copyWith(
      color: AppColors.mutedLight,
    ),
    prefixIconColor: AppColors.primary,
    contentPadding: EdgeInsets.symmetric(
      horizontal: AppSizes.md,
      vertical: AppSizes.md,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      borderSide: BorderSide(color: AppColors.primary, width: AppSizes.borderThin),
    ),
  );
}
