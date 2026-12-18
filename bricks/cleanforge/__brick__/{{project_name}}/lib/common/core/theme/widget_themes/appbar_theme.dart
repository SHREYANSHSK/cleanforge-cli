import 'package:flutter/material.dart';
import 'package:{{package_name}}/common//resources/app_resources/app_colors.dart';
import 'package:{{package_name}}/common//resources/app_resources/app_sizes.dart';

class RAppBarTheme {
  RAppBarTheme._();

  static AppBarThemeData lightAppBarTheme = AppBarThemeData(
    elevation: 0,
    centerTitle: true,
    scrolledUnderElevation: 0,
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    iconTheme: IconThemeData(color: AppColors.black, size: AppSizes.iconLg),
    actionsIconTheme: IconThemeData(
      color: AppColors.primary,
      size: AppSizes.iconLg,
    ),
  );

  static AppBarThemeData darkAppBarTheme = AppBarThemeData(
    elevation: 0,
    centerTitle: true,
    scrolledUnderElevation: 0,
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    iconTheme: IconThemeData(color: AppColors.white, size: AppSizes.iconLg),
    actionsIconTheme: IconThemeData(
      color: AppColors.primary,
      size: AppSizes.iconLg,
    ),
  );
}
