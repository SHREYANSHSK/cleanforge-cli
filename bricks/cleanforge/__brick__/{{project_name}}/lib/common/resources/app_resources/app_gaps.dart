import 'package:flutter/widgets.dart';

import 'app_sizes.dart';

/// Pre-built constant [SizedBox] gaps aligned with [AppSizes] spacing tokens.
class AppGaps {
  const AppGaps._();

  // Vertical gaps
  static const SizedBox h2 = SizedBox(height: AppSizes.xxs);
  static const SizedBox h4 = SizedBox(height: AppSizes.xs);
  static const SizedBox h8 = SizedBox(height: AppSizes.sm);
  static const SizedBox h12 = SizedBox(height: AppSizes.md);
  static const SizedBox h16 = SizedBox(height: AppSizes.lg);
  static const SizedBox h20 = SizedBox(height: AppSizes.xl);
  static const SizedBox h24 = SizedBox(height: AppSizes.xxl);
  static const SizedBox h32 = SizedBox(height: AppSizes.xxxl);
  static const SizedBox h48 = SizedBox(height: AppSizes.huge);

  // Horizontal gaps
  static const SizedBox w2 = SizedBox(width: AppSizes.xxs);
  static const SizedBox w4 = SizedBox(width: AppSizes.xs);
  static const SizedBox w8 = SizedBox(width: AppSizes.sm);
  static const SizedBox w12 = SizedBox(width: AppSizes.md);
  static const SizedBox w16 = SizedBox(width: AppSizes.lg);
  static const SizedBox w20 = SizedBox(width: AppSizes.xl);
  static const SizedBox w24 = SizedBox(width: AppSizes.xxl);
  static const SizedBox w32 = SizedBox(width: AppSizes.xxxl);
  static const SizedBox w48 = SizedBox(width: AppSizes.huge);
}
