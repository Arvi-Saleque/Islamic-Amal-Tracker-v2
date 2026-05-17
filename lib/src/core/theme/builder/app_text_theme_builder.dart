part of '../app_theme.dart';

TextTheme _buildTextTheme(AppThemeTokens tokens) {
  return TextTheme(
    displayLarge: TextStyle(
      color: tokens.textPrimary,
      fontSize: 52,
      fontWeight: FontWeight.w900,
      letterSpacing: 0,
    ),
    displayMedium: TextStyle(
      color: tokens.textPrimary,
      fontSize: 42,
      fontWeight: FontWeight.w900,
      letterSpacing: 0,
    ),
    displaySmall: TextStyle(
      color: tokens.textPrimary,
      fontSize: 32,
      fontWeight: FontWeight.w900,
      letterSpacing: 0,
    ),
    headlineLarge: TextStyle(
      color: tokens.textPrimary,
      fontSize: 26,
      fontWeight: FontWeight.w900,
      letterSpacing: 0,
    ),
    headlineMedium: TextStyle(
      color: tokens.textPrimary,
      fontSize: 22,
      fontWeight: FontWeight.w800,
      letterSpacing: 0,
    ),
    headlineSmall: TextStyle(
      color: tokens.textPrimary,
      fontSize: 19,
      fontWeight: FontWeight.w800,
      letterSpacing: 0,
    ),
    titleLarge: TextStyle(
      color: tokens.textPrimary,
      fontSize: 17,
      fontWeight: FontWeight.w800,
      letterSpacing: 0,
    ),
    titleMedium: TextStyle(
      color: tokens.textPrimary,
      fontSize: 15,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    titleSmall: TextStyle(
      color: tokens.textPrimary,
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    bodyLarge: TextStyle(
      color: tokens.textPrimary,
      fontSize: 14.5,
      fontWeight: FontWeight.w500,
      height: AppLineHeights.comfortable,
      letterSpacing: 0,
    ),
    bodyMedium: TextStyle(
      color: tokens.textPrimary,
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      height: AppLineHeights.comfortable,
      letterSpacing: 0,
    ),
    bodySmall: TextStyle(
      color: tokens.textSecondary,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      height: 1.4,
      letterSpacing: 0,
    ),
    labelLarge: TextStyle(
      color: tokens.textPrimary,
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    labelMedium: TextStyle(
      color: tokens.textSecondary,
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    labelSmall: TextStyle(
      color: tokens.textMuted,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
  );
}
