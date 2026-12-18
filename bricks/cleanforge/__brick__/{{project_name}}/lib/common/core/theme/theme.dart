import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';
import 'package:flutter/material.dart';
import 'widget_themes/appbar_theme.dart';
import 'widget_themes/bottom_sheet_theme.dart';
import 'widget_themes/checkbox_theme.dart';
import 'widget_themes/chip_theme.dart';
import 'widget_themes/drawer_theme.dart';
import 'widget_themes/dropdown_menu_theme.dart';
import 'widget_themes/elevated_button_theme.dart';
import 'widget_themes/floating_action_button_theme.dart';
import 'widget_themes/list_tile_theme.dart';
import 'widget_themes/outlined_button_theme.dart';
import 'widget_themes/text_button_theme.dart';
import 'widget_themes/input_decoration_theme.dart';
import 'widget_themes/text_theme.dart';

/// [AppTheme] provides centralized Material 3 light and dark theme configuration.
class AppTheme {
  const AppTheme._();

  static const ColorScheme _lightColorScheme = ColorScheme.light(
    primary: AppColors.primaryDark,
    onPrimary: AppColors.white,
    secondary: AppColors.purple,
    onSecondary: AppColors.white,
    error: AppColors.red,
    onError: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.black,
  );

  static const ColorScheme _darkColorScheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.black,
    secondary: AppColors.purple,
    onSecondary: AppColors.white,
    error: AppColors.red,
    onError: AppColors.white,
    surface: AppColors.surfaceDark,
    onSurface: AppColors.white,
  );

  /// Light theme configuration for the app.
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: _lightColorScheme,
    disabledColor: AppColors.mutedLight,
    chipTheme: RChipTheme.lightChipTheme,
    scaffoldBackgroundColor: AppColors.white,
    textTheme: RTextTheme.lightTextTheme,
    appBarTheme: RAppBarTheme.lightAppBarTheme,
    checkboxTheme: RCheckboxTheme.lightCheckboxTheme,
    bottomSheetTheme: RBottomSheetTheme.lightBottomSheetTheme,
    elevatedButtonTheme: RElevatedButtonTheme.lightElevatedButtonTheme,
    outlinedButtonTheme: ROutlinedButtonTheme.lightOutlinedButtonTheme,
    textButtonTheme: RTextButtonTheme.lightTextButtonTheme,
    inputDecorationTheme: RTextFormFieldTheme.lightInputDecorationTheme,
    drawerTheme: RDrawerTheme.lightDrawerTheme,
    floatingActionButtonTheme:
        RFloatingActionButtonTheme.lightFloatingActionButtonTheme,
    listTileTheme: RListTileTheme.lightListTileTheme,
    dropdownMenuTheme: RDropdownMenuTheme.lightDropdownMenuTheme,
    iconTheme: const IconThemeData(color: AppColors.black),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(
        iconColor: WidgetStatePropertyAll(AppColors.black),
      ),
    ),
  );

  /// Dark theme configuration for the app.
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: _darkColorScheme,
    disabledColor: AppColors.mutedLight,
    chipTheme: RChipTheme.darkChipTheme,
    scaffoldBackgroundColor: AppColors.black,
    textTheme: RTextTheme.darkTextTheme,
    appBarTheme: RAppBarTheme.darkAppBarTheme,
    checkboxTheme: RCheckboxTheme.darkCheckboxTheme,
    bottomSheetTheme: RBottomSheetTheme.darkBottomSheetTheme,
    elevatedButtonTheme: RElevatedButtonTheme.darkElevatedButtonTheme,
    outlinedButtonTheme: ROutlinedButtonTheme.darkOutlinedButtonTheme,
    textButtonTheme: RTextButtonTheme.darkTextButtonTheme,
    inputDecorationTheme: RTextFormFieldTheme.darkInputDecorationTheme,
    drawerTheme: RDrawerTheme.darkDrawerTheme,
    floatingActionButtonTheme:
        RFloatingActionButtonTheme.darkFloatingActionButtonTheme,
    listTileTheme: RListTileTheme.darkListTileTheme,
    dropdownMenuTheme: RDropdownMenuTheme.darkDropdownMenuTheme,
    iconTheme: const IconThemeData(color: AppColors.white),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(
        iconColor: WidgetStatePropertyAll(AppColors.white),
      ),
    ),
  );
}
