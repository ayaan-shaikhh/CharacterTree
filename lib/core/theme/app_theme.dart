import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Global Material theme.
final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  fontFamily: 'Inter', // falls back to the system font if Inter isn't bundled
  scaffoldBackgroundColor: pageBg,
  colorScheme: ColorScheme.fromSeed(seedColor: primary).copyWith(primary: primary, secondary: secondary, onSurface: ink),
);
