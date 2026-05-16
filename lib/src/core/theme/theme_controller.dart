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
        Color(0xFF2C0B16),
        Color(0xFFFFF7A3),
        Color(0xFFEC662F),
      ],
      AppThemePreset.mosqueAqua => const [
        Color(0xFFC7DCCD),
        Color(0xFF0C5969),
        Color(0xFFA63511),
      ],
      AppThemePreset.emeraldEmber => const [
        Color(0xFF070E0D),
        Color(0xFFF4B045),
        Color(0xFF4B9C5A),
      ],
      AppThemePreset.deepTealNight => const [
        Color(0xFF141A20),
        Color(0xFF2C576A),
        Color(0xFFD0D1D3),
      ],
      AppThemePreset.manuscriptSepia => const [
        Color(0xFF1F1F1D),
        Color(0xFFB58364),
        Color(0xFFBB360E),
      ],
      AppThemePreset.lanternGold => const [
        Color(0xFF04080D),
        Color(0xFFB78C4E),
        Color(0xFF3EC6CC),
      ],
    };
  }
}
