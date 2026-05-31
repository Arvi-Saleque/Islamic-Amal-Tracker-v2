import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import 'app_theme_preset.dart';

export 'app_theme_preset.dart';

const appThemeSettingKey = 'app.theme';

final themeSettingsRepositoryProvider = Provider<ThemeSettingsRepository>((
  ref,
) {
  return ThemeSettingsRepository(database: ref.watch(appDatabaseProvider));
});

final themeControllerProvider =
    NotifierProvider<ThemeController, AppThemePreset>(ThemeController.new);

class ThemeSettingsRepository {
  ThemeSettingsRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Future<String?> getThemeName() async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(appThemeSettingKey));
    return (await query.getSingleOrNull())?.value;
  }

  Future<void> setThemeName(String themeName) {
    return _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: appThemeSettingKey,
            value: themeName,
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }
}

class ThemeController extends Notifier<AppThemePreset> {
  var _disposed = false;
  var _hasUserSelectedTheme = false;

  @override
  AppThemePreset build() {
    ref.onDispose(() => _disposed = true);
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
