import 'package:flutter/material.dart';

/// Go Directly — Design System Colors
/// Based on the brand guidelines: Navy + Coral + Lavender
abstract class AppColors {
  // ─── Primary Brand Colors ───────────────────────────────────────────────────
  static const Color navy = Color(0xFF1B2A4A);
  static const Color navyDeep = Color(0xFF0F1D36);
  static const Color navyMid = Color(0xFF243556);
  static const Color navyLight = Color(0xFF2D4270);

  static const Color coral = Color(0xFFE8573A);
  static const Color coralLight = Color(0xFFF07A60);
  static const Color coralDark = Color(0xFFC4432A);

  static const Color lavender = Color(0xFFB8C4E0);
  static const Color lavenderLight = Color(0xFFD8E2F5);
  static const Color lavenderDark = Color(0xFF8A9DC7);

  // ─── Neutral Colors ─────────────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFF8FAFF);
  static const Color grey50 = Color(0xFFF0F4FC);
  static const Color grey100 = Color(0xFFE4EAF5);
  static const Color grey200 = Color(0xFFCAD3E8);
  static const Color grey300 = Color(0xFFCBD5E1);
  static const Color grey400 = Color(0xFF8A9DC7);
  static const Color grey500 = Color(0xFF6B7280);
  static const Color grey600 = Color(0xFF5A6A8A);
  static const Color grey700 = Color(0xFF374151);
  static const Color grey800 = Color(0xFF2D3A55);

  // ─── Semantic Colors ────────────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);

  // ─── Star Rating ────────────────────────────────────────────────────────────
  static const Color star = Color(0xFFF59E0B);

  // ─── Glass Morphism Colors ──────────────────────────────────────────────────
  static const Color glassWhite15 = Color(0x26FFFFFF);  // rgba(255,255,255,0.15)
  static const Color glassWhite25 = Color(0x40FFFFFF);  // rgba(255,255,255,0.25)
  static const Color glassWhite40 = Color(0x66FFFFFF);  // rgba(255,255,255,0.40)
  static const Color glassNavy35 = Color(0x591B2A4A);   // rgba(27,42,74,0.35)
  static const Color glassBorderLight = Color(0x4DFFFFFF); // rgba(255,255,255,0.30)
  static const Color glassBorderMedium = Color(0x80FFFFFF); // rgba(255,255,255,0.50)

  // ─── Gradient Stops ─────────────────────────────────────────────────────────
  static const List<Color> gradientBrand = [navy, navyMid, navyLight];
  static const List<Color> gradientCoral = [coral, coralLight];
  static const List<Color> gradientHero = [navyDeep, navy, navyLight];
  static const List<Color> gradientCard = [Colors.transparent, Color(0xE61B2A4A)];

  // ─── Shadows ────────────────────────────────────────────────────────────────
  static List<BoxShadow> get shadowSm => [
    BoxShadow(
      color: navyDeep.withAlpha(20),
      blurRadius: 4,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get shadowMd => [
    BoxShadow(
      color: navyDeep.withAlpha(30),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get shadowLg => [
    BoxShadow(
      color: navyDeep.withAlpha(40),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get shadowXl => [
    BoxShadow(
      color: navyDeep.withAlpha(50),
      blurRadius: 48,
      offset: const Offset(0, 16),
    ),
  ];

  static List<BoxShadow> get shadowCoral => [
    BoxShadow(
      color: coral.withAlpha(90),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get shadowGlass => [
    BoxShadow(
      color: navyDeep.withAlpha(38),
      blurRadius: 32,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.white.withAlpha(77),
      blurRadius: 0,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get glowCoral => [
    BoxShadow(
      color: coral.withAlpha(102),
      blurRadius: 20,
      spreadRadius: 0,
      offset: Offset.zero,
    ),
    BoxShadow(
      color: coral.withAlpha(38),
      blurRadius: 60,
      spreadRadius: 0,
      offset: Offset.zero,
    ),
  ];
}
