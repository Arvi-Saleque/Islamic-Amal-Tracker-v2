import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/data/settings_repository.dart';
import '../sync/sync_write_identity.dart';
import 'app_theme_preset.dart';

export 'app_theme_preset.dart';

const appThemeSettingKey = 'app.theme';

final themeSettingsRepositoryProvider = Provider<ThemeSettingsRepository>((
  ref,
) {
  return ThemeSettingsRepository(
    settingsRepository: ref.watch(settingsRepositoryProvider),
  );
});

final themeControllerProvider =
    NotifierProvider<ThemeController, AppThemePreset>(ThemeController.new);

class ThemeSettingsRepository {
  ThemeSettingsRepository({required SettingsRepository settingsRepository})
    : _settingsRepository = settingsRepository;

  final SettingsRepository _settingsRepository;

  Future<String?> getThemeName() {
    return _settingsRepository.getSettingValue(appThemeSettingKey);
  }

  Stream<String?> watchThemeName() {
    return _settingsRepository.watchSettingValue(appThemeSettingKey);
  }

  Future<void> setThemeName(String themeName) {
    return _settingsRepository.setSettingValue(
      appThemeSettingKey,
      themeName,
      intent: SyncWriteIntent.systemGenerated,
    );
  }
}

class ThemeController extends Notifier<AppThemePreset> {
  var _disposed = false;
  var _hasUserSelectedTheme = false;

  @override
  AppThemePreset build() {
    ref.onDispose(() => _disposed = true);

    // Listen to changes from the database (e.g. from sync)
    ref.listen(
      StreamProvider(
        (ref) => ref.watch(themeSettingsRepositoryProvider).watchThemeName(),
      ),
      (previous, next) {
        if (_disposed || _hasUserSelectedTheme) return;
        final themeName = next.value;
        final savedTheme = _themeFromName(themeName);
        if (savedTheme != null) {
          state = savedTheme;
        }
      },
    );

    unawaited(_loadSavedTheme());
    return AppThemePreset.iamLight;
  }

  void selectTheme(AppThemePreset preset) {
    _hasUserSelectedTheme = true;
    state = preset;
    unawaited(
      ref.read(themeSettingsRepositoryProvider).setThemeName(preset.name),
    );
  }

  Future<void> _loadSavedTheme() async {
    final themeName = await ref
        .read(themeSettingsRepositoryProvider)
        .getThemeName();
    final savedTheme = _themeFromName(themeName);
    if (_disposed || _hasUserSelectedTheme || savedTheme == null) return;

    state = savedTheme;
  }
}

AppThemePreset? _themeFromName(String? themeName) {
  if (themeName == null || themeName.isEmpty) return null;

  for (final preset in AppThemePreset.values) {
    if (preset.name == themeName) return preset;
  }

  return null;
}
