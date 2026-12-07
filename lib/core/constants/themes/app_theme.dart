import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Brand colours, taken from the web app's `--vnvh-*` tokens.
abstract final class AppColors {
  static const primary = Color(0xFFE55A2B);
  static const primaryStrong = Color(0xFFC3441B);
  static const ink = Color(0xFF182420);
  static const muted = Color(0xFF54625E);
  static const soft = Color(0xFFFFF0E6);
  static const surface = Color(0xFFF7F8F7);
  static const line = Color(0xFFE8E8E8);
  static const success = Color(0xFF287A4D);
  // Tints for pills and notes (the web's promo screens). Text on each passes 4.5:1.
  static const successSoft = Color(0xFFE6F2EB);
  static const warningSoft = Color(0xFFFFF3D1);
  static const warningInk = Color(0xFF7A5200);
}

// Bundled in assets/fonts (not fetched from Google at runtime).
const _body = 'BeVietnamPro';
const _display = 'BricolageGrotesque';

TextStyle _displayStyle(double size) => TextStyle(
      fontFamily: _display,
      fontFamilyFallback: const [_body], // Vietnamese glyphs if the display face lacks one
      fontSize: size.sp,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)], // variable font: weight is an axis
      color: AppColors.ink,
    );

/// Every Material text style with its font size through `.sp`.
TextTheme _scaled(TextTheme t) {
  TextStyle? sp(TextStyle? s) => s?.fontSize == null ? s : s!.copyWith(fontSize: s.fontSize!.sp);
  return t.copyWith(
    displayLarge: sp(t.displayLarge),
    displayMedium: sp(t.displayMedium),
    displaySmall: sp(t.displaySmall),
    headlineLarge: sp(t.headlineLarge),
    headlineMedium: sp(t.headlineMedium),
    headlineSmall: sp(t.headlineSmall),
    titleLarge: sp(t.titleLarge),
    titleMedium: sp(t.titleMedium),
    titleSmall: sp(t.titleSmall),
    bodyLarge: sp(t.bodyLarge),
    bodyMedium: sp(t.bodyMedium),
    bodySmall: sp(t.bodySmall),
    labelLarge: sp(t.labelLarge),
    labelMedium: sp(t.labelMedium),
    labelSmall: sp(t.labelSmall),
  );
}

/// Needs ScreenUtil initialised (VnvhApp builds it under `ScreenUtilInit`): every font size
/// here goes through `.sp`. Widgets read sizes from this text theme, never hard-code them.
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primaryStrong,
    onPrimary: Colors.white,
    secondary: AppColors.primary,
    surface: Colors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.line,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: _body);
  return base.copyWith(
    scaffoldBackgroundColor: Colors.white,
    // The system text scale (Dynamic Type) still applies on top of `.sp`.
    textTheme: _scaled(base.textTheme).copyWith(
      headlineMedium: _displayStyle(26),
      headlineSmall: _displayStyle(22),
      titleLarge: _displayStyle(20),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: _displayStyle(20),
      // Screens pad their content 16.w; the title lines up with it (AppBar's own default is a fixed 16).
      titleSpacing: 16.w,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.soft,
    ),
  );
}
