import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_theme_preset.dart';

export 'app_theme_preset.dart';

final themeControllerProvider =
    NotifierProvider<ThemeController, AppThemePreset>(ThemeController.new);

class ThemeController extends Notifier<AppThemePreset> {
  @override
  AppThemePreset build() => AppThemePreset.minimalWhite;

  void selectTheme(AppThemePreset preset) {
    state = preset;
  }
}
