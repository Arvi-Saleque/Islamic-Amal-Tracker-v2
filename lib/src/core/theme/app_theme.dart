import 'package:flutter/material.dart';

import 'app_theme_preset.dart';
import 'app_theme_tokens.dart';

part 'builder/app_theme_builder.dart';
part 'builder/app_color_scheme_builder.dart';
part 'builder/app_text_theme_builder.dart';
part 'builder/app_component_themes.dart';

part 'palettes/app_theme_palette.dart';
part 'palettes/iam_light_palette.dart';
part 'palettes/iam_dark_palette.dart';
part 'palettes/legacy_palettes.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData fromPreset(AppThemePreset preset) {
    final palette = _paletteFor(preset);
    final tokens = _applyPresetOverrides(preset, palette.tokens);
    final colorScheme = _colorSchemeFor(palette);
    return _buildThemeData(tokens, colorScheme);
  }

  static AppThemeTokens tokensForPreset(AppThemePreset preset) {
    return _applyPresetOverrides(preset, _paletteFor(preset).tokens);
  }
}
