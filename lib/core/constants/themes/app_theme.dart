import 'package:flutter/material.dart';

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
}

// Bundled in assets/fonts (not fetched from Google at runtime).
const _body = 'BeVietnamPro';
const _display = 'BricolageGrotesque';

TextStyle _displayStyle(double size) => TextStyle(
      fontFamily: _display,
      fontFamilyFallback: const [_body], // Vietnamese glyphs if the display face lacks one
      fontSize: size,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)], // variable font: weight is an axis
      color: AppColors.ink,
    );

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
    textTheme: base.textTheme.copyWith(
      headlineMedium: _displayStyle(26),
      headlineSmall: _displayStyle(22),
      titleLarge: _displayStyle(20),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: _displayStyle(20),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.soft,
    ),
  );
}
