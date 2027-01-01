import 'package:flutter/material.dart';

abstract final class AppColors {
  static const ink = Color(0xFF0F172A); // slate 900
  static const muted = Color(0xFF64748B); // slate 500
  static const faint = Color(0xFF94A3B8); // slate 400
  static const line = Color(0xFFE2E8F0); // slate 200
  static const soft = Color(0xFFF1F5F9); // slate 100
  static const page = Color(0xFFF8FAFC); // slate 50
  static const emerald = Color(0xFF10B981);
  static const emeraldDark = Color(0xFF059669);
  static const indigo = Color(0xFF6366F1);
  static const amber = Color(0xFFF59E0B);
  static const rose = Color(0xFFF43F5E);
  static const sky = Color(0xFF0EA5E9);
}

/// 8px spacing system.
abstract final class Gap {
  static const xs = 4.0, s = 8.0, m = 16.0, l = 24.0, xl = 32.0;
}

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.emerald).copyWith(
    primary: AppColors.ink,
    onPrimary: Colors.white,
    secondary: AppColors.emerald,
    surface: Colors.white,
    surfaceContainerHigh: Colors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.line,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  final input = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Segoe UI',
    scaffoldBackgroundColor: AppColors.page,
    dividerColor: AppColors.line,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.soft,
      border: input,
      enabledBorder: input,
      focusedBorder: input.copyWith(
        borderSide: const BorderSide(color: AppColors.emerald, width: 2),
      ),
    ),
  );
}
