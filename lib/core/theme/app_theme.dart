import 'package:flutter/material.dart';

class AppColors {
  // Primary Navy & Dark Blues (EduFlow design system)
  static const primary = Color(0xFF0F172A); // Slate / Dark Navy
  static const navyButton = Color(0xFF1E293B); // Dark Navy for buttons & FABs
  static const brandBlue = Color(0xFF1D4ED8); // Vibrant Blue for hero card & highlights
  static const heroBlueStart = Color(0xFF1E40AF);
  static const heroBlueEnd = Color(0xFF2563EB);

  // Neutral Backgrounds & Cards
  static const background = Color(0xFFF8FAFC); // Off-White / Soft Blue-Gray
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0); // Subtle Border
  static const divider = Color(0xFFF1F5F9);

  // Accents & Badges
  static const success = Color(0xFF059669); // Emerald Green (Progress / Complete)
  static const successBg = Color(0xFFECFDF5);
  static const warning = Color(0xFFD97706); // Amber (Offline pill text)
  static const warningBg = Color(0xFFFEF3C7); // Warm Yellow Pill
  static const error = Color(0xFFDC2626);
  static const errorBg = Color(0xFFFEF2F2);

  // Category Tag Colors (Notes / Categories)
  static const purpleTagBg = Color(0xFFF3E8FF);
  static const purpleTagText = Color(0xFF7E22CE);
  static const blueTagBg = Color(0xFFEFF6FF);
  static const blueTagText = Color(0xFF1D4ED8);
  static const greenTagBg = Color(0xFFECFDF5);
  static const greenTagText = Color(0xFF047857);

  // Text Colors
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFF94A3B8);
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.success,
      error: AppColors.error,
      surface: AppColors.surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.brandBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navyButton,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
