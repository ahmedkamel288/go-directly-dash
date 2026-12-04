import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_text_styles.dart';

/// Main MaterialTheme for Go Directly
class AppTheme {
  AppTheme._();

  // ─── Light Theme ────────────────────────────────────────────────────────────
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: _colorScheme,
    scaffoldBackgroundColor: AppColors.offWhite,
    fontFamily: AppTextStyles.fontOutfit,
    visualDensity: VisualDensity.adaptivePlatformDensity,

    // ─── AppBar ─────────────────────────────────────────────────────────────
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.white,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      titleTextStyle: AppTextStyles.h3.copyWith(
        color: AppColors.white,
      ),
      centerTitle: true,
    ),

    // ─── ElevatedButton ─────────────────────────────────────────────────────
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.coral,
        foregroundColor: AppColors.white,
        elevation: 0,
        minimumSize: Size(64, AppDimens.btnHeightMd),
        padding: EdgeInsets.symmetric(
          horizontal: AppDimens.s6,
          vertical: AppDimens.s3,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppDimens.bRadiusFull,
        ),
        textStyle: AppTextStyles.btnMd,
        shadowColor: Colors.transparent,
      ),
    ),

    // ─── OutlinedButton ─────────────────────────────────────────────────────
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        side: const BorderSide(color: AppColors.navy, width: 1.5),
        minimumSize: Size(64, AppDimens.btnHeightMd),
        padding: EdgeInsets.symmetric(
          horizontal: AppDimens.s6,
          vertical: AppDimens.s3,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppDimens.bRadiusFull,
        ),
        textStyle: AppTextStyles.btnMd,
      ),
    ),

    // ─── TextButton ─────────────────────────────────────────────────────────
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.coral,
        textStyle: AppTextStyles.btnSm.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: AppColors.coral,
        ),
      ),
    ),

    // ─── InputDecoration ────────────────────────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppDimens.s5,
        vertical: AppDimens.s4,
      ),
      border: OutlineInputBorder(
        borderRadius: AppDimens.bRadiusXl,
        borderSide: const BorderSide(color: AppColors.lavender, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppDimens.bRadiusXl,
        borderSide: const BorderSide(color: AppColors.lavender, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppDimens.bRadiusXl,
        borderSide: const BorderSide(color: AppColors.coral, width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppDimens.bRadiusXl,
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppDimens.bRadiusXl,
        borderSide: const BorderSide(color: AppColors.error, width: 2.0),
      ),
      hintStyle: AppTextStyles.bodyMd.copyWith(color: AppColors.grey400),
      labelStyle: AppTextStyles.labelMd.copyWith(color: AppColors.grey600),
      errorStyle: AppTextStyles.bodyXs.copyWith(color: AppColors.error),
    ),

    // ─── Card ───────────────────────────────────────────────────────────────
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppDimens.bRadius2xl,
      ),
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
    ),

    // ─── Chip ───────────────────────────────────────────────────────────────
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.lavenderLight,
      selectedColor: AppColors.coral,
      labelStyle: AppTextStyles.labelSm.copyWith(color: AppColors.navy),
      padding: EdgeInsets.symmetric(
        horizontal: AppDimens.s3,
        vertical: AppDimens.s1,
      ),
      shape: const StadiumBorder(),
    ),

    // ─── Bottom Navigation ──────────────────────────────────────────────────
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.white,
      selectedItemColor: AppColors.coral,
      unselectedItemColor: AppColors.grey400,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
      showSelectedLabels: true,
      showUnselectedLabels: true,
    ),

    // ─── Divider ────────────────────────────────────────────────────────────
    dividerTheme: const DividerThemeData(
      color: AppColors.grey100,
      thickness: 1,
      space: 0,
    ),

    // ─── Dialog ─────────────────────────────────────────────────────────────
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppDimens.bRadius3xl,
      ),
      titleTextStyle: AppTextStyles.h3.copyWith(color: AppColors.navy),
      contentTextStyle: AppTextStyles.bodyMd.copyWith(color: AppColors.grey600),
    ),

    // ─── SnackBar ───────────────────────────────────────────────────────────
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.navy,
      contentTextStyle: AppTextStyles.bodyMd.copyWith(color: AppColors.white),
      shape: RoundedRectangleBorder(
        borderRadius: AppDimens.bRadiusXl,
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
    ),

    // ─── Progress Indicator ─────────────────────────────────────────────────
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.coral,
      linearTrackColor: AppColors.lavenderLight,
    ),

    // ─── Checkbox ───────────────────────────────────────────────────────────
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.coral;
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(AppColors.white),
      side: const BorderSide(color: AppColors.lavender, width: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: AppDimens.bRadiusSm,
      ),
    ),

    // ─── Switch ─────────────────────────────────────────────────────────────
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.coral;
        return AppColors.grey400;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.coral.withAlpha(50);
        }
        return AppColors.grey200;
      }),
    ),

    // ─── Text Theme ─────────────────────────────────────────────────────────
    textTheme: TextTheme(
      displayLarge:  AppTextStyles.display5xl.copyWith(color: AppColors.navy),
      displayMedium: AppTextStyles.display4xl.copyWith(color: AppColors.navy),
      displaySmall:  AppTextStyles.display3xl.copyWith(color: AppColors.navy),
      headlineLarge: AppTextStyles.h1.copyWith(color: AppColors.navy),
      headlineMedium: AppTextStyles.h2.copyWith(color: AppColors.navy),
      headlineSmall: AppTextStyles.h3.copyWith(color: AppColors.navy),
      titleLarge:    AppTextStyles.h4.copyWith(color: AppColors.navy),
      titleMedium:   AppTextStyles.h5.copyWith(color: AppColors.navy),
      titleSmall:    AppTextStyles.labelLg.copyWith(color: AppColors.navy),
      bodyLarge:     AppTextStyles.bodyLg.copyWith(color: AppColors.grey800),
      bodyMedium:    AppTextStyles.bodyMd.copyWith(color: AppColors.grey800),
      bodySmall:     AppTextStyles.bodySm.copyWith(color: AppColors.grey600),
      labelLarge:    AppTextStyles.labelLg.copyWith(color: AppColors.navy),
      labelMedium:   AppTextStyles.labelMd.copyWith(color: AppColors.navy),
      labelSmall:    AppTextStyles.labelSm.copyWith(color: AppColors.grey600),
    ),
  );

  // ─── Color Scheme ───────────────────────────────────────────────────────────
  static const ColorScheme _colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.navy,
    onPrimary: AppColors.white,
    primaryContainer: AppColors.navyLight,
    onPrimaryContainer: AppColors.white,
    secondary: AppColors.coral,
    onSecondary: AppColors.white,
    secondaryContainer: Color(0xFFFFE8E2),
    onSecondaryContainer: AppColors.coralDark,
    tertiary: AppColors.lavender,
    onTertiary: AppColors.navy,
    tertiaryContainer: AppColors.lavenderLight,
    onTertiaryContainer: AppColors.navyDeep,
    error: AppColors.error,
    onError: AppColors.white,
    errorContainer: AppColors.errorLight,
    onErrorContainer: AppColors.error,
    surface: AppColors.white,
    onSurface: AppColors.navy,
    surfaceContainerHighest: AppColors.grey50,
    onSurfaceVariant: AppColors.grey600,
    outline: AppColors.lavender,
    outlineVariant: AppColors.grey200,
    shadow: AppColors.navyDeep,
    scrim: AppColors.navyDeep,
    inverseSurface: AppColors.navyDeep,
    onInverseSurface: AppColors.white,
    inversePrimary: AppColors.lavenderLight,
  );
}
