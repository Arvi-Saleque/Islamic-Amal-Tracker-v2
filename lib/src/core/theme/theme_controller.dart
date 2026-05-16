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

enum AppThemePreset { minimalWhite, softGreen, ivoryGold, blackGold }
