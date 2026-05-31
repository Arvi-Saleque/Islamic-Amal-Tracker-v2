import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';

const appLocaleSettingKey = 'app.locale';

final localeSettingsRepositoryProvider = Provider<LocaleSettingsRepository>((
  ref,
) {
  return LocaleSettingsRepository(database: ref.watch(appDatabaseProvider));
});

final localeControllerProvider = NotifierProvider<LocaleController, Locale?>(
  LocaleController.new,
);

class LocaleSettingsRepository {
  LocaleSettingsRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Future<String?> getLocaleCode() async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(appLocaleSettingKey));
    return (await query.getSingleOrNull())?.value;
  }

  Future<void> setLocaleCode(String localeCode) {
    return _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: appLocaleSettingKey,
            value: localeCode,
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  Future<void> clearLocaleCode() {
    return (_database.delete(
      _database.appSettings,
    )..where((setting) => setting.key.equals(appLocaleSettingKey))).go();
  }
}

class LocaleController extends Notifier<Locale?> {
  var _disposed = false;

  @override
  Locale? build() {
    ref.onDispose(() => _disposed = true);
    unawaited(_loadSavedLocale());
    return null;
  }

  Future<void> useSystemLocale() async {
    await ref.read(localeSettingsRepositoryProvider).clearLocaleCode();
    if (_disposed) return;
    state = null;
  }

  Future<void> setLocale(Locale locale) async {
    await ref
        .read(localeSettingsRepositoryProvider)
        .setLocaleCode(locale.languageCode);
    if (_disposed) return;
    state = locale;
  }

  Future<void> _loadSavedLocale() async {
    final localeCode = await ref
        .read(localeSettingsRepositoryProvider)
        .getLocaleCode();
    if (_disposed || localeCode == null || localeCode.isEmpty) return;

    state = Locale(localeCode);
  }
}
