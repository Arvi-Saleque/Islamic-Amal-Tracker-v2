import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final themeControllerProvider =
    NotifierProvider<ThemeController, AppThemePreset>(ThemeController.new);

class ThemeController extends Notifier<AppThemePreset> {
  @override
  AppThemePreset build() => AppThemePreset.minimalWhite;

  void selectTheme(AppThemePreset preset) {
    state = preset;
  }
}

enum AppThemePreset {
  minimalWhite,
  softGreen,
  ivoryGold,
  blackGold,
  ramadanEmber,
  mosqueAqua,
  emeraldEmber,
  deepTealNight,
  manuscriptSepia,
  lanternGold,
}

extension AppThemePresetPreview on AppThemePreset {
  List<Color> get previewColors {
    return switch (this) {
      AppThemePreset.minimalWhite => const [
        Color(0xFFFAFAF7),
        Color(0xFF1F7A5A),
        Color(0xFFB88A2E),
      ],
      AppThemePreset.softGreen => const [
        Color(0xFFF3F7F0),
        Color(0xFF246B4D),
        Color(0xFF7E8B46),
      ],
      AppThemePreset.ivoryGold => const [
        Color(0xFFFBF8EF),
        Color(0xFF7B5E20),
        Color(0xFF1F6F5B),
      ],
      AppThemePreset.blackGold => const [
        Color(0xFF111411),
        Color(0xFFD5AF54),
        Color(0xFF54B39C),
      ],
      AppThemePreset.ramadanEmber => const [
        Color(0xFF1A0E1F),
        Color(0xFFE5B872),
        Color(0xFFC8632E),
      ],
      AppThemePreset.mosqueAqua => const [
        Color(0xFFEAF2F0),
        Color(0xFF0C5969),
        Color(0xFFA63511),
      ],
      AppThemePreset.emeraldEmber => const [
        Color(0xFF0B1F18),
        Color(0xFF2E8F5E),
        Color(0xFFD4AC5B),
      ],
      AppThemePreset.deepTealNight => const [
        Color(0xFF0A1A24),
        Color(0xFF3C8BA6),
        Color(0xFFD5E1E8),
      ],
      AppThemePreset.manuscriptSepia => const [
        Color(0xFFF4EBD3),
        Color(0xFF6E4A28),
        Color(0xFF7E843E),
      ],
      AppThemePreset.lanternGold => const [
        Color(0xFF0A0908),
        Color(0xFFE5B871),
        Color(0xFFC26A3B),
      ],
    };
  }
}
