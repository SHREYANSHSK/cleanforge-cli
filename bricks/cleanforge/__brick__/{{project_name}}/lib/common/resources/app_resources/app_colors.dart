import 'package:flutter/material.dart';

/// Centralized color palette using consistent ARGB hex literals and semantic names.
class AppColors {
  const AppColors._();

  // Brand
  static const Color primary = Color(0xFF00FFFF);
  static const Color primaryDark = Color(0xFF0E3239);
  static const Color primaryLight = Color(0x3300FFFF);
  static const Color primaryVariant = Color(0xFF00E5CF);

  // Accents & status
  static const Color purple = Color(0xFF8B5CF6);
  static const Color purpleBg = Color(0x338B5CF6);
  static const Color red = Color(0xFFFB2C36);
  static const Color redBg = Color(0x33FB2C36);
  static const Color yellow = Color(0xFFF0B100);
  static const Color yellowBg = Color(0x33F0B100);
  static const Color green = Color(0xFF00C950);
  static const Color greenBg = Color(0x3300C950);
  static const Color blue = Color(0xFF3B82F6);
  static const Color blueBg = Color(0x333B82F6);

  // Neutrals & surfaces
  static const Color black = Color(0xFF000000);
  static const Color backgroundDark = Color(0xFF0C0C0C);
  static const Color surfaceDarkest = Color(0xFF0A0A0A);
  static const Color surfaceDark = Color(0xFF111111);
  static const Color cardBackground = Color(0xFF1A1A1A);
  static const Color surfaceElevated = Color(0xFF1F1F1F);
  static const Color borderDark = Color(0xFF333333);
  static const Color overlayDark = Color(0x80111111);
  static const Color mutedLight = Color(0xFFA3A3A3);
  static const Color white = Color(0xFFFFFFFF);
  static const Color transparent = Colors.transparent;
}
