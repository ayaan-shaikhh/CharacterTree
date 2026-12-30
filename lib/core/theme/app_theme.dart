import 'package:flutter/material.dart';

abstract final class AppColors {
  static const indigo = Color(0xFF4338CA);
  static const lavender = Color(0xFFC4B5FD);
  static const ivory = Color(0xFFF8F7F2);
  static const gold = Color(0xFFD4AF37);
  static const charcoal = Color(0xFF25243A);
}

/// 8px spacing system.
abstract final class Gap {
  static const xs = 4.0, s = 8.0, m = 16.0, l = 24.0, xl = 32.0;
}

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.indigo).copyWith(
    primary: AppColors.indigo,
    secondary: AppColors.lavender,
    tertiary: AppColors.gold,
    surface: AppColors.ivory,
    onSurface: AppColors.charcoal,
  );
  final base = ThemeData(colorScheme: scheme, scaffoldBackgroundColor: AppColors.ivory);
  const tabular = [FontFeature.tabularFigures()];
  TextStyle? t(TextStyle? s) => s?.copyWith(fontFeatures: tabular);
  final x = base.textTheme;
  return base.copyWith(
    textTheme: x.copyWith(
      headlineMedium: t(x.headlineMedium),
      titleLarge: t(x.titleLarge),
      titleMedium: t(x.titleMedium),
      bodyLarge: t(x.bodyLarge),
      bodyMedium: t(x.bodyMedium),
      labelLarge: t(x.labelLarge),
    ),
  );
}
