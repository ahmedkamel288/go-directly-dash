import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Typography tokens for Go Directly
/// LTR: Outfit | RTL: Cairo — loaded via google_fonts package
abstract class AppTextStyles {
  // ─── Font Family Names (for fontFamily property) ─────────────────────────
  static const String fontOutfit = 'Outfit';
  static const String fontCairo = 'Cairo';

  // ─── Base Style Builder ───────────────────────────────────────────────────
  static TextStyle _outfit({
    required double size,
    required FontWeight weight,
    double height = 1.5,
    double? letterSpacing,
    Color? color,
  }) {
    return GoogleFonts.outfit(
      fontSize: size.sp,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextStyle _cairo({
    required double size,
    required FontWeight weight,
    double height = 1.6,
    Color? color,
  }) {
    return GoogleFonts.cairo(
      fontSize: size.sp,
      fontWeight: weight,
      height: height,
      color: color,
    );
  }

  // ─── Display (Outfit) ─────────────────────────────────────────────────────
  static TextStyle get display6xl => _outfit(size: 46, weight: FontWeight.w900, height: 1.0);
  static TextStyle get display5xl => _outfit(size: 36, weight: FontWeight.w900, height: 1.1);
  static TextStyle get display4xl => _outfit(size: 28, weight: FontWeight.w800, height: 1.2);
  static TextStyle get display3xl => _outfit(size: 24, weight: FontWeight.w700, height: 1.3);

  // ─── Headings (Outfit) ────────────────────────────────────────────────────
  static TextStyle get h1 => _outfit(size: 22, weight: FontWeight.w700, height: 1.3);
  static TextStyle get h2 => _outfit(size: 19, weight: FontWeight.w700, height: 1.3);
  static TextStyle get h3 => _outfit(size: 17, weight: FontWeight.w600, height: 1.4);
  static TextStyle get h4 => _outfit(size: 15, weight: FontWeight.w600, height: 1.4);
  static TextStyle get h5 => _outfit(size: 13.5, weight: FontWeight.w600, height: 1.5);

  // ─── Body (Outfit) ────────────────────────────────────────────────────────
  static TextStyle get bodyLg => _outfit(size: 15, weight: FontWeight.w400, height: 1.6);
  static TextStyle get bodyMd => _outfit(size: 13.5, weight: FontWeight.w400, height: 1.7);
  static TextStyle get bodySm => _outfit(size: 12, weight: FontWeight.w400, height: 1.6);
  static TextStyle get bodyXs => _outfit(size: 10.5, weight: FontWeight.w400, height: 1.5);

  // ─── Labels (Outfit) ─────────────────────────────────────────────────────
  static TextStyle get labelLg => _outfit(size: 14, weight: FontWeight.w500);
  static TextStyle get labelMd => _outfit(size: 12.5, weight: FontWeight.w500);
  static TextStyle get labelSm => _outfit(size: 11, weight: FontWeight.w500, letterSpacing: 0.4);
  static TextStyle get caption  => _outfit(size: 10, weight: FontWeight.w400, height: 1.4);

  // ─── Buttons (Outfit) ─────────────────────────────────────────────────────
  static TextStyle get btnLg => _outfit(size: 15, weight: FontWeight.w700);
  static TextStyle get btnMd => _outfit(size: 13.5, weight: FontWeight.w600);
  static TextStyle get btnSm => _outfit(size: 12, weight: FontWeight.w600);

  // ─── Stats (Outfit) ───────────────────────────────────────────────────────
  static TextStyle get statLg => _outfit(size: 28, weight: FontWeight.w900);
  static TextStyle get statMd => _outfit(size: 20, weight: FontWeight.w800);
  static TextStyle get statSm => _outfit(size: 15, weight: FontWeight.w700);

  // ─── Arabic (Cairo) ───────────────────────────────────────────────────────
  static TextStyle get arH1    => _cairo(size: 22, weight: FontWeight.w700, height: 1.4);
  static TextStyle get arH2    => _cairo(size: 19, weight: FontWeight.w700, height: 1.4);
  static TextStyle get arH3    => _cairo(size: 16.5, weight: FontWeight.w600, height: 1.5);
  static TextStyle get arH4    => _cairo(size: 15, weight: FontWeight.w600, height: 1.5);
  static TextStyle get arBodyLg => _cairo(size: 15, weight: FontWeight.w400, height: 1.8);
  static TextStyle get arBodyMd => _cairo(size: 13.5, weight: FontWeight.w400, height: 1.8);
  static TextStyle get arBodySm => _cairo(size: 12, weight: FontWeight.w400, height: 1.7);
  static TextStyle get arBodyXs => _cairo(size: 10.5, weight: FontWeight.w400, height: 1.6);
  static TextStyle get arBtnLg  => _cairo(size: 15, weight: FontWeight.w700, height: 1.5);
  static TextStyle get arBtnMd  => _cairo(size: 13.5, weight: FontWeight.w700, height: 1.5);
  static TextStyle get arBtnSm  => _cairo(size: 12, weight: FontWeight.w600, height: 1.5);
  static TextStyle get arLabelMd => _cairo(size: 12.5, weight: FontWeight.w600, height: 1.5);
  static TextStyle get arLabelSm => _cairo(size: 11, weight: FontWeight.w600, height: 1.5);
  static TextStyle get arStatMd  => _cairo(size: 20, weight: FontWeight.w800, height: 1.2);
  static TextStyle get arStatSm  => _cairo(size: 15, weight: FontWeight.w700, height: 1.2);
  static TextStyle get arCaption => _cairo(size: 10, weight: FontWeight.w400, height: 1.5);
}
