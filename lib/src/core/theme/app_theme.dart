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

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: seed.background,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: seed.background,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        color: seed.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: seed.outline),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: seed.surface,
        indicatorColor: seed.primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            color: colorScheme.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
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
        ),
      ],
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
        primary: Color(0xFFFFF7A3),
        secondary: Color(0xFFEC662F),
        background: Color(0xFF2C0B16),
        surface: Color(0xFF3C1420),
        surfaceMuted: Color(0xFF53465E),
        outline: Color(0xFF670E1D),
        success: Color(0xFFE4C86C),
        warning: Color(0xFFEC662F),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFFFFF7A3),
        amal: Color(0xFFEC662F),
        dhikr: Color(0xFFEC2E27),
        dua: Color(0xFF9E8EA8),
      ),
      AppThemePreset.mosqueAqua => const _ThemeSeed(
        brightness: Brightness.light,
        primary: Color(0xFF0C5969),
        secondary: Color(0xFFA63511),
        background: Color(0xFFC7DCCD),
        surface: Color(0xFFF4FBF7),
        surfaceMuted: Color(0xFFB6D3D3),
        outline: Color(0xFF91B7B7),
        success: Color(0xFF2E7D55),
        warning: Color(0xFFD4692E),
        error: Color(0xFFB3261E),
        prayer: Color(0xFF0C5969),
        amal: Color(0xFFA63511),
        dhikr: Color(0xFFD4692E),
        dua: Color(0xFF4EB7CA),
      ),
      AppThemePreset.emeraldEmber => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFFF4B045),
        secondary: Color(0xFF4B9C5A),
        background: Color(0xFF070E0D),
        surface: Color(0xFF17463A),
        surfaceMuted: Color(0xFF297156),
        outline: Color(0xFF752D17),
        success: Color(0xFF4B9C5A),
        warning: Color(0xFFE57E2F),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFF4B9C5A),
        amal: Color(0xFFF4B045),
        dhikr: Color(0xFFE57E2F),
        dua: Color(0xFF297156),
      ),
      AppThemePreset.deepTealNight => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFF2C576A),
        secondary: Color(0xFF828D96),
        background: Color(0xFF141A20),
        surface: Color(0xFF07354C),
        surfaceMuted: Color(0xFF45525A),
        outline: Color(0xFF6F7375),
        success: Color(0xFF8DB8B5),
        warning: Color(0xFFD0D1D3),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFF82AFC0),
        amal: Color(0xFF6F7375),
        dhikr: Color(0xFFD0D1D3),
        dua: Color(0xFF45525A),
      ),
      AppThemePreset.manuscriptSepia => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFFB58364),
        secondary: Color(0xFFBB360E),
        background: Color(0xFF1F1F1D),
        surface: Color(0xFF423D3F),
        surfaceMuted: Color(0xFF817C73),
        outline: Color(0xFF58120C),
        success: Color(0xFF9B978C),
        warning: Color(0xFFBB360E),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFF9B978C),
        amal: Color(0xFFB58364),
        dhikr: Color(0xFFBB360E),
        dua: Color(0xFF817C73),
      ),
      AppThemePreset.lanternGold => const _ThemeSeed(
        brightness: Brightness.dark,
        primary: Color(0xFFB78C4E),
        secondary: Color(0xFF3EC6CC),
        background: Color(0xFF04080D),
        surface: Color(0xFF011525),
        surfaceMuted: Color(0xFF0D4158),
        outline: Color(0xFF825C2F),
        success: Color(0xFF3EC6CC),
        warning: Color(0xFFB78C4E),
        error: Color(0xFFFFB4AB),
        prayer: Color(0xFF3EC6CC),
        amal: Color(0xFFB78C4E),
        dhikr: Color(0xFF198EA2),
        dua: Color(0xFF825C2F),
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
