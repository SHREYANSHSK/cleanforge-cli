import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_text_styles.dart';

/// Light and dark Material 3 [TextTheme] definitions backed by [AppTextStyles].
class RTextTheme {
  const RTextTheme._();

  /// Defines the text theme for the light mode of the application.
  static TextTheme get lightTextTheme => AppTextStyles.textTheme.apply(
        bodyColor: AppColors.black,
        displayColor: AppColors.black,
      );

  /// Defines the text theme for the dark mode of the application.
  static TextTheme get darkTextTheme => AppTextStyles.textTheme.apply(
        bodyColor: AppColors.white,
        displayColor: AppColors.white,
      );
}
