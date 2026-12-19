import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF0A1014);
  static const surface = Color(0xFF131C22);
  static const surfaceHigh = Color(0xFF1A2630);
  static const primary = Color(0xFF2EC4B6);
}

abstract final class AppTheme {
  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    ),
  );
}