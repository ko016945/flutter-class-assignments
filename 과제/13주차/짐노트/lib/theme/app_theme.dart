import 'package:flutter/material.dart';

/// App-wide color palette matching the forest green & mint workout UI.
abstract final class AppColors {
  static const Color primary = Color(0xFF144D36);
  static const Color primaryDark = Color(0xFF0E3A28);
  static const Color mintSurface = Color(0xFFDCEBE3);
  static const Color mintSoft = Color(0xFFEAF3EE);
  static const Color background = Color(0xFFF4F6F5);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF8FAF9);
  static const Color border = Color(0xFFE3E8E5);
  static const Color segmentedBg = Color(0xFFE7ECE9);
  static const Color textPrimary = Color(0xFF1A221E);
  static const Color textSecondary = Color(0xFF6B7771);
}

/// Application theme configuration.
abstract final class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
