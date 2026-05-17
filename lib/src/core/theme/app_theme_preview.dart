import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'app_theme_preset.dart';

extension AppThemePresetPreview on AppThemePreset {
  List<Color> get previewColors {
    final tokens = AppTheme.tokensForPreset(this);
    return [
      tokens.pageBackground,
      tokens.primaryAccent,
      tokens.secondaryAccent,
    ];
  }
}
