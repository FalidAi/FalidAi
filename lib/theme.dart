import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Чёрно-фиолетовая палитра
  static const bg = Color(0xFF0F0B15); // глубокий чёрный с фиолетовым подтоном
  static const surface = Color(0xFF1A1124); // тёмно-фиолетовые карточки
  static const surfaceLight = Color(0xFF241733);
  static const accent = Color(0xFF9D4EDD); // фирменный фиолетовый
  static const accentPurple = Color(0xFF7C4DFF);
  static const accentPink = Color(0xFFC77DFF);
  static const textPrimary = Color(0xFFF0EAF8);
  static const textSecondary = Color(0xFF9A8FB0);
  static const error = Color(0xFFFF5470);
  static const success = Color(0xFF00E676);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7C4DFF), Color(0xFF9D4EDD), Color(0xFFC77DFF)],
  );
}

final InputDecorationTheme _inputTheme = InputDecorationTheme(
  filled: true,
  fillColor: AppColors.surface,
  labelStyle: const TextStyle(color: AppColors.textSecondary),
  hintStyle: const TextStyle(color: AppColors.textSecondary),
  prefixIconColor: AppColors.textSecondary,
  contentPadding:
      const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide.none,
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.surfaceLight),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
  ),
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.error),
  ),
);

final ThemeData appTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.bg,
  primaryColor: AppColors.accent,
  colorScheme: const ColorScheme.dark(
    primary: AppColors.accent,
    secondary: AppColors.accentPurple,
    surface: AppColors.surface,
    error: AppColors.error,
  ),
  textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).apply(
    bodyColor: AppColors.textPrimary,
    displayColor: AppColors.textPrimary,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    elevation: 0,
    centerTitle: false,
    titleTextStyle: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
  ),
  inputDecorationTheme: _inputTheme,
  snackBarTheme: SnackBarThemeData(
    backgroundColor: AppColors.surfaceLight,
    contentTextStyle: const TextStyle(color: AppColors.textPrimary),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: AppColors.accent,
    foregroundColor: Colors.white,
  ),
  cardTheme: CardTheme(
    color: AppColors.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.accent,
      foregroundColor: Colors.white,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: AppColors.accentPink),
  ),
  dividerColor: AppColors.surfaceLight,
);
