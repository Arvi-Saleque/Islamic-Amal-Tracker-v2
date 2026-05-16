import 'package:flutter/material.dart';

import 'app_theme_tokens.dart';
import 'theme_controller.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData fromPreset(AppThemePreset preset) {
    final seed = _seedFor(preset);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed.primary,
      brightness: seed.brightness,
      primary: seed.primary,
      secondary: seed.secondary,
      surface: seed.surface,
      error: seed.error,
    );

    final onSurface = colorScheme.onSurface;
    final onSurfaceVariant = colorScheme.onSurfaceVariant;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: seed.background,
      fontFamily: 'Roboto',
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: seed.background,
        foregroundColor: onSurface,
        titleTextStyle: TextStyle(
          color: onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      textTheme: _buildTextTheme(onSurface, onSurfaceVariant),
      cardTheme: CardThemeData(
        color: seed.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg + 4),
          side: BorderSide(color: seed.outline),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: seed.outline,
        space: 1,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: seed.surface,
        indicatorColor: seed.primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            color: onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: seed.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: seed.surfaceMuted,
        side: BorderSide(color: seed.outline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 2,
        ),
        labelStyle: TextStyle(
          color: onSurface,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: seed.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg + 4),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: seed.surface,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg + 12),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: onSurface,
        contentTextStyle: TextStyle(color: seed.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: seed.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: seed.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: seed.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: seed.primary, width: 1.4),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: onSurfaceVariant,
        textColor: onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      iconTheme: IconThemeData(color: onSurfaceVariant, size: 22),
      extensions: [
        AppThemeTokens(
          surfaceMuted: seed.surfaceMuted,
          outlineSubtle: seed.outline,
          success: seed.success,
          warning: seed.warning,
          prayer: seed.prayer,
          amal: seed.amal,
          dhikr: seed.dhikr,
          dua: seed.dua,
          // Nav tokens — derived from colorScheme so they work for every theme
          selectedNavBackground: colorScheme.primary.withValues(alpha: 0.12),
          selectedNavForeground: colorScheme.primary,
          unselectedNavForeground: colorScheme.onSurfaceVariant,
          // Card shadow — the base shadow colour (alpha applied at usage site)
          cardShadow: colorScheme.shadow,
          // Progress bar track — subtle outline colour
          progressTrack: seed.outline,
        ),
      ],
    );
  }

  static TextTheme _buildTextTheme(Color onSurface, Color onSurfaceVariant) {
    return TextTheme(
      displayLarge: TextStyle(
        color: onSurface,
        fontSize: 52,
        fontWeight: FontWeight.w900,
        letterSpacing: -1.0,
      ),
      displayMedium: TextStyle(
        color: onSurface,
        fontSize: 42,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.8,
      ),
      displaySmall: TextStyle(
        color: onSurface,
        fontSize: 32,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
      ),
      headlineLarge: TextStyle(
        color: onSurface,
        fontSize: 26,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
      headlineMedium: TextStyle(
        color: onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      headlineSmall: TextStyle(
        color: onSurface,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.1,
      ),
      titleLarge: TextStyle(
        color: onSurface,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: TextStyle(
        color: onSurface,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: TextStyle(
        color: onSurface,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: TextStyle(
        color: onSurface,
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        height: 1.45,
      ),
      bodyMedium: TextStyle(
        color: onSurface,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        color: onSurfaceVariant,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
      ),
      labelLarge: TextStyle(
        color: onSurface,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        color: onSurfaceVariant,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      labelSmall: TextStyle(
        color: onSurfaceVariant,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      ),
    );
  }

  static _ThemeSeed _seedFor(AppThemePreset preset) {
    return switch (preset) {
      AppThemePreset.minimalWhite => const _ThemeSeed(
        brightness: Brightness.light,
        primary: Color(0xFF1F7A5A),
        secondary: Color(0xFFB88A2E),
        background: Color(0xFFFAFAF7),
        surface: Color(0xFFFFFFFF),
        surfaceMuted: Color(0xFFF1F3EE),
        outline: Color(0xFFE1E5DC),
        success: Color(0xFF2E7D55),
        warning: Color(0xFFC47F20),
        error: Color(0xFFB3261E),
        prayer: Color(0xFF2F6F73),
        amal: Color(0xFF6C7A32),
        dhikr: Color(0xFF8B6F2A),
        dua: Color(0xFF516E9E),
      ),
      AppThemePreset.softGreen => const _ThemeSeed(
        brightness: Brightness.light,
        primary: Color(0xFF246B4D),
        secondary: Color(0xFF7E8B46),
        background: Color(0xFFF3F7F0),
        surface: Color(0xFFFFFFFF),
        surfaceMuted: Color(0xFFE8EFE3),
        outline: Color(0xFFD6E0D0),
        success: Color(0xFF26704D),
        warning: Color(0xFFB37622),
        error: Color(0xFFB3261E),
        prayer: Color(0xFF246B4D),
        amal: Color(0xFF71813F),
        dhikr: Color(0xFF9A7B2F),
        dua: Color(0xFF3B6F88),
      ),
      AppThemePreset.ivoryGold => const _ThemeSeed(
        brightness: Brightness.light,
        primary: Color(0xFF7B5E20),
        secondary: Color(0xFF1F6F5B),
        background: Color(0xFFFBF8EF),
        surface: Color(0xFFFFFCF4),
        surfaceMuted: Color(0xFFF0E7D2),
        outline: Color(0xFFE4D6B7),
        success: Color(0xFF2E7654),
        warning: Color(0xFFC08A25),
        error: Color(0xFFB3261E),
        prayer: Color(0xFF2F6F68),
        amal: Color(0xFF7B5E20),
        dhikr: Color(0xFF9C7423),
        dua: Color(0xFF725C91),
      ),
      AppThemePreset.blackGold => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFFD5AF54),
        secondary: Color(0xFFC8B17A),
        background: Color(0xFF111411),
        surface: Color(0xFF1A1E1A),
        surfaceMuted: Color(0xFF232A24),
        outline: Color(0xFF31382F),
        success: Color(0xFFC8B17A),
        warning: Color(0xFFD5AF54),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFFD5AF54),
        amal: Color(0xFFD5AF54),
        dhikr: Color(0xFFC8B17A),
        dua: Color(0xFFB8A06E),
      ),
      AppThemePreset.ramadanEmber => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFFE5B872),
        secondary: Color(0xFFC8632E),
        background: Color(0xFF1A0E1F),
        surface: Color(0xFF281B33),
        surfaceMuted: Color(0xFF332542),
        outline: Color(0xFF463357),
        success: Color(0xFFB7D4A8),
        warning: Color(0xFFE5B872),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFFE5B872),
        amal: Color(0xFFC8632E),
        dhikr: Color(0xFFD9A36E),
        dua: Color(0xFFB59FCB),
      ),
      AppThemePreset.mosqueAqua => const _ThemeSeed(
        brightness: Brightness.light,
        primary: Color(0xFF0C5969),
        secondary: Color(0xFFA63511),
        background: Color(0xFFEAF2F0),
        surface: Color(0xFFF8FCFA),
        surfaceMuted: Color(0xFFDCE9E5),
        outline: Color(0xFFB9CFC9),
        success: Color(0xFF2E7D55),
        warning: Color(0xFFD4692E),
        error: Color(0xFFB3261E),
        prayer: Color(0xFF0C5969),
        amal: Color(0xFFA63511),
        dhikr: Color(0xFFD4692E),
        dua: Color(0xFF3A8FA0),
      ),
      AppThemePreset.emeraldEmber => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFF2E8F5E),
        secondary: Color(0xFFD4AC5B),
        background: Color(0xFF0B1F18),
        surface: Color(0xFF143628),
        surfaceMuted: Color(0xFF1C4633),
        outline: Color(0xFF275541),
        success: Color(0xFF4FB37C),
        warning: Color(0xFFD4AC5B),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFF2E8F5E),
        amal: Color(0xFFD4AC5B),
        dhikr: Color(0xFFA5BE7E),
        dua: Color(0xFF6AB8B8),
      ),
      AppThemePreset.deepTealNight => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFF3C8BA6),
        secondary: Color(0xFFD5E1E8),
        background: Color(0xFF0A1A24),
        surface: Color(0xFF112B3A),
        surfaceMuted: Color(0xFF173648),
        outline: Color(0xFF254A5E),
        success: Color(0xFF5EB8B0),
        warning: Color(0xFFE0C277),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFF3C8BA6),
        amal: Color(0xFFD5E1E8),
        dhikr: Color(0xFFE0C277),
        dua: Color(0xFF7AC0D4),
      ),
      AppThemePreset.manuscriptSepia => const _ThemeSeed(
        brightness: Brightness.light,
        primary: Color(0xFF6E4A28),
        secondary: Color(0xFF7E843E),
        background: Color(0xFFF4EBD3),
        surface: Color(0xFFFCF6E5),
        surfaceMuted: Color(0xFFEADFC1),
        outline: Color(0xFFD6C69E),
        success: Color(0xFF6B7E3C),
        warning: Color(0xFFB97727),
        error: Color(0xFFB3261E),
        prayer: Color(0xFF7E843E),
        amal: Color(0xFF6E4A28),
        dhikr: Color(0xFFB97727),
        dua: Color(0xFF445A78),
      ),
      AppThemePreset.lanternGold => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFFE5B871),
        secondary: Color(0xFFC26A3B),
        background: Color(0xFF0A0908),
        surface: Color(0xFF1C1610),
        surfaceMuted: Color(0xFF2A2118),
        outline: Color(0xFF3D3024),
        success: Color(0xFFB7C97E),
        warning: Color(0xFFE5B871),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFFE5B871),
        amal: Color(0xFFC26A3B),
        dhikr: Color(0xFFD8956A),
        dua: Color(0xFFEED9B7),
      ),
    };
  }
}

class _ThemeSeed {
  const _ThemeSeed({
    required this.brightness,
    required this.primary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.outline,
    required this.success,
    required this.warning,
    required this.error,
    required this.prayer,
    required this.amal,
    required this.dhikr,
    required this.dua,
  });

  final Brightness brightness;
  final Color primary;
  final Color secondary;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color outline;
  final Color success;
  final Color warning;
  final Color error;
  final Color prayer;
  final Color amal;
  final Color dhikr;
  final Color dua;
}
