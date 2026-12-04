import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Spacing, radius, and layout tokens
abstract class AppDimens {
  // ─── Spacing Scale ──────────────────────────────────────────────────────────
  static double get s0_5 => 1.5.w;
  static double get s1   => 3.0.w;
  static double get s1_5 => 4.5.w;
  static double get s2   => 6.0.w;
  static double get s2_5 => 8.0.w;
  static double get s3   => 10.0.w;
  static double get s3_5 => 11.5.w;
  static double get s4   => 13.0.w;
  static double get s4_5 => 15.0.w;
  static double get s5   => 17.0.w;
  static double get s6   => 20.0.w;
  static double get s7   => 23.0.w;
  static double get s8   => 26.0.w;
  static double get s10  => 32.0.w;
  static double get s12  => 38.0.w;
  static double get s14  => 44.0.w;
  static double get s16  => 50.0.w;
  static double get s18  => 56.0.w;
  static double get s20  => 64.0.w;
  static double get s24  => 76.0.w;
  static double get s32  => 96.0.w;

  // ─── Padding Aliases ────────────────────────────────────────────────────────
  static double get p0_5 => s0_5;
  static double get p1   => s1;
  static double get p1_5 => s1_5;
  static double get p2   => s2;
  static double get p2_5 => s2_5;
  static double get p3   => s3;
  static double get p3_5 => s3_5;
  static double get p4   => s4;
  static double get p4_5 => s4_5;
  static double get p5   => s5;
  static double get p6   => s6;
  static double get p7   => s7;
  static double get p8   => s8;
  static double get p10  => s10;
  static double get p12  => s12;
  static double get p16  => s16;

  // ─── Border Radius ──────────────────────────────────────────────────────────
  static double get radiusXs   => 3.0.r;
  static double get radiusSm   => 5.0.r;
  static double get radiusMd   => 7.0.r;
  static double get radiusLg   => 10.0.r;
  static double get radiusXl   => 13.0.r;
  static double get radius2xl  => 18.0.r;
  static double get radius3xl  => 24.0.r;
  static double get radius4xl  => 30.0.r;
  static double get radiusFull => 999.0.r;

  // ─── Border Radius Objects ──────────────────────────────────────────────────
  static BorderRadius get bRadiusSm   => BorderRadius.all(Radius.circular(radiusSm));
  static BorderRadius get bRadiusMd   => BorderRadius.all(Radius.circular(radiusMd));
  static BorderRadius get bRadiusLg   => BorderRadius.all(Radius.circular(radiusLg));
  static BorderRadius get bRadiusXl   => BorderRadius.all(Radius.circular(radiusXl));
  static BorderRadius get bRadius2xl  => BorderRadius.all(Radius.circular(radius2xl));
  static BorderRadius get bRadius3xl  => BorderRadius.all(Radius.circular(radius3xl));
  static BorderRadius get bRadiusFull => BorderRadius.all(Radius.circular(radiusFull));

  // ─── Icon Sizes ─────────────────────────────────────────────────────────────
  static double get icon3xs => 10.0.w;
  static double get icon2xs => 12.0.w;
  static double get iconXs  => 14.0.w;
  static double get iconSm  => 17.0.w;
  static double get iconMd  => 21.0.w;
  static double get iconLg  => 26.0.w;
  static double get iconXl  => 36.0.w;
  static double get icon2xl => 48.0.w;

  // ─── Button Heights ─────────────────────────────────────────────────────────
  static double get btnHeightSm => 34.0.h;
  static double get btnHeightMd => 44.0.h;
  static double get btnHeightLg => 50.0.h;
  static double get btnHeightXl => 56.0.h;

  // ─── Layout ─────────────────────────────────────────────────────────────────
  static double get navbarHeight => 54.0.h;
  static double get bottomNavHeight => 60.0.h;
  static double get sidebarWidth => 240.0.w;
  static double get sidebarCollapsedWidth => 72.0.w;
  static double get pageHPad => 16.0.w;   // horizontal page padding
  static double get pageVPad => 18.0.h;   // vertical page padding
  static double get sectionGap => 26.0.h; // gap between page sections
  static double get cardGap => 12.0.w;    // gap between cards in grid

  // ─── Component Sizes ────────────────────────────────────────────────────────
  static double get logoPickerSize => 100.0.w;
  static double get galleryThumbSize => 85.0.w;
  static double get avatarXs => 20.0.w;
  static double get avatarSm => 30.0.w;
  static double get avatarMd => 40.0.w;
  static double get avatarLg => 52.0.w;
  static double get avatarXl => 66.0.w;
  static double get instituteCardWidth => 260.0.w;
  static double get instituteCardImageHeight => 140.0.h;
  static double get countryCardWidth => 140.0.w;

  // ─── Opacity ────────────────────────────────────────────────────────────────
  static const double opacityDisabled = 0.4;
  static const double opacityOverlay = 0.6;
  static const double opacityGlass = 0.15;

  // ─── Animation Durations ────────────────────────────────────────────────────
  static const Duration durationFast    = Duration(milliseconds: 150);
  static const Duration durationNormal  = Duration(milliseconds: 300);
  static const Duration durationSlow    = Duration(milliseconds: 500);
  static const Duration durationSlower  = Duration(milliseconds: 700);
  static const Duration durationSlowest = Duration(milliseconds: 1000);

  // ─── Curves ─────────────────────────────────────────────────────────────────
  static const Curve curveDefault  = Curves.easeInOut;
  static const Curve curveBounce   = Curves.elasticOut;
  static const Curve curveSmooth   = Curves.fastOutSlowIn;
  static const Curve curveSnappy   = Curves.easeOut;
}

/// Responsive extensions on BuildContext for adaptive layouts
extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;

  bool get isMobile => screenWidth < 600;
  bool get isTablet => screenWidth >= 600 && screenWidth < 1024;
  bool get isDesktop => screenWidth >= 1024;

  T responsive<T>({
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop && desktop != null) return desktop;
    if (isTablet && tablet != null) return tablet;
    return mobile;
  }

  double responsiveDialogWidth({double maxWidth = 560}) {
    return min(maxWidth, screenWidth * 0.92);
  }

  double responsiveFormWidth({double maxWidth = 480}) {
    return min(maxWidth, screenWidth * 0.92);
  }
}
