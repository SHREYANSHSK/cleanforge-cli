import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_sizes.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_text_styles.dart';

class RTextButtonTheme {
  RTextButtonTheme._();

  /// Theme configuration for TextButton in light mode.
  static final lightTextButtonTheme = TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.white,
      disabledForegroundColor: AppColors.mutedLight,
      backgroundColor: Colors.transparent,
      side: BorderSide.none,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      iconSize: AppSizes.iconSm,
      textStyle:
          AppTextStyles.labelLarge.copyWith(color: AppColors.black),
    ),
  );

  /// Theme configuration for TextButton in dark mode.
  static final darkTextButtonTheme = TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.white,
      disabledForegroundColor: AppColors.mutedLight,
      backgroundColor: Colors.transparent,
      side: BorderSide.none,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      iconSize: AppSizes.iconSm,
      textStyle:
          AppTextStyles.labelLarge.copyWith(color: AppColors.white),
    ),
  );
}
