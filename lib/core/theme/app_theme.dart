import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF0B0D12);
  static const surface = Color(0xFF151822);
  static const surfaceHigh = Color(0xFF1B1F2E);
  static const primary = Color(0xFF3D7BFF);
  static const danger = Color(0xFFE5484D);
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