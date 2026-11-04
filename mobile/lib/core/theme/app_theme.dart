import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const _fraunces = 'Fraunces';
  static const _inter = 'Inter';
  static const _mono = 'JetBrainsMono';

  static const textTheme = TextTheme(
    // Large headings (design: h2 30/36).
    headlineMedium: TextStyle(
      fontFamily: _fraunces,
      fontSize: 30,
      height: 36 / 30,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.75,
      color: AppColors.ink,
    ),
    // Screen headings (design: h2 26/32).
    headlineSmall: TextStyle(
      fontFamily: _fraunces,
      fontSize: 26,
      height: 32 / 26,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.75,
      color: AppColors.ink,
    ),
    // Header bar titles (design: h1 20).
    titleLarge: TextStyle(
      fontFamily: _fraunces,
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    // Section headings (design: h3 17/24).
    titleMedium: TextStyle(
      fontFamily: _fraunces,
      fontSize: 17,
      height: 24 / 17,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    bodyMedium: TextStyle(
      fontFamily: _inter,
      fontSize: 14,
      height: 20 / 14,
      color: AppColors.ink,
    ),
    // Small secondary text (design: .xs).
    bodySmall: TextStyle(
      fontFamily: _inter,
      fontSize: 12,
      height: 16 / 12,
      color: AppColors.muted,
    ),
    labelLarge: TextStyle(
      fontFamily: _inter,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    // Field labels.
    labelMedium: TextStyle(
      fontFamily: _inter,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
    // Small uppercase eyebrow labels. Write the text in capitals.
    labelSmall: TextStyle(
      fontFamily: _mono,
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 2.4,
      color: AppColors.rust,
    ),
  );

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.rust,
      onPrimary: AppColors.card,
      secondary: AppColors.gold,
      onSecondary: AppColors.ink,
      error: AppColors.red,
      onError: AppColors.card,
      surface: AppColors.card,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
    );

    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color),
        );

    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const buttonText = TextStyle(
      fontFamily: _inter,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: _inter,
      scaffoldBackgroundColor: AppColors.bg,
      dividerColor: AppColors.line,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: _fraunces,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        shape: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: AppColors.card.withValues(alpha: 0.8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        hintStyle: TextStyle(
          fontFamily: _inter,
          fontSize: 14,
          color: AppColors.muted.withValues(alpha: 0.6),
        ),
        helperStyle: const TextStyle(fontFamily: _inter, fontSize: 12, color: AppColors.muted),
        errorStyle: const TextStyle(fontFamily: _inter, fontSize: 12, color: AppColors.red),
        border: border(AppColors.line),
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.rust),
        errorBorder: border(AppColors.red),
        focusedErrorBorder: border(AppColors.red),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: buttonShape,
          textStyle: buttonText,
          elevation: 0,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.muted,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: buttonShape,
          textStyle: buttonText,
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.rust,
          textStyle: const TextStyle(
            fontFamily: _inter,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.rust),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: TextStyle(fontFamily: _inter, fontSize: 13, color: AppColors.card),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
      ),
    );
  }
}
