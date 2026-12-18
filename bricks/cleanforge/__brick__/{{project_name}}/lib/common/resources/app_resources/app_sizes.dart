import 'package:flutter/widgets.dart';

/// Semantic spacing, sizing, border radius, and responsive breakpoint tokens
/// on a consistent 4pt/8pt grid.
class AppSizes {
  const AppSizes._();

  // Base spacing unit
  static const double base = 4;

  // Spacing scale (padding, margins, gaps)
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  // Border widths
  static const double borderThin = 1;
  static const double borderThick = 2;

  // Corner radii
  static const double radiusXs = 4;
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusFull = 999;

  // Icon sizes
  static const double iconXs = 12;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 32;

  // Layout & control sizes
  static const double buttonHeight = 48;
  static const double maxContentWidth = 1200;

  // Responsive breakpoints (logical pixels)
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 1024;

  /// Returns `true` when the viewport width is smaller than [mobileBreakpoint].
  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < mobileBreakpoint;

  /// Returns `true` when the viewport width is between [mobileBreakpoint] and
  /// [tabletBreakpoint].
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= mobileBreakpoint && width < tabletBreakpoint;
  }

  /// Returns `true` when the viewport width is at least [tabletBreakpoint].
  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;
}
