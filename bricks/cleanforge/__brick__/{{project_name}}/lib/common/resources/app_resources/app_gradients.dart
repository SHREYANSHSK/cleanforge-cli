import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Shared gradient tokens for cards, overlays, and branded surfaces.
class AppGradients {
  const AppGradients._();

  static const LinearGradient cyanPurpleGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      AppColors.primary,
      AppColors.purple,
    ],
  );

  static const LinearGradient blackGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.transparent,
      AppColors.black,
    ],
  );
}
