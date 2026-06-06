import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/data/settings_repository.dart';
import '../sync/sync_write_identity.dart';

const appLocaleSettingKey = 'app.locale';

final localeSettingsRepositoryProvider = Provider<LocaleSettingsRepository>((
  ref,
) {
  return LocaleSettingsRepository(
    settingsRepository: ref.watch(settingsRepositoryProvider),
  );
});

final localeControllerProvider = NotifierProvider<LocaleController, Locale?>(
  LocaleController.new,
);

class LocaleSettingsRepository {
  LocaleSettingsRepository({required SettingsRepository settingsRepository})
    : _settingsRepository = settingsRepository;

  final SettingsRepository _settingsRepository;

  Future<String?> getLocaleCode() {
    return _settingsRepository.getSettingValue(appLocaleSettingKey);
  }

  Stream<String?> watchLocaleCode() {
    return _settingsRepository.watchSettingValue(appLocaleSettingKey);
  }

  Future<void> setLocaleCode(String localeCode) {
    return _settingsRepository.setSettingValue(
      appLocaleSettingKey,
      localeCode,
      intent: SyncWriteIntent.systemGenerated,
    );
  }

  Future<void> clearLocaleCode() {
    return _settingsRepository.clearSettingValue(
      appLocaleSettingKey,
      intent: SyncWriteIntent.systemGenerated,
    );
  }
}

class LocaleController extends Notifier<Locale?> {
  var _disposed = false;

  @override
  Locale? build() {
    ref.onDispose(() => _disposed = true);

    // Listen to changes from the database
    ref.listen(
      StreamProvider(
        (ref) => ref.watch(localeSettingsRepositoryProvider).watchLocaleCode(),
      ),
      (previous, next) {
        if (_disposed) return;
        final localeCode = next.value;
        if (localeCode == null || localeCode.isEmpty) {
          state = null;
        } else {
          state = Locale(localeCode);
        }
      },
    );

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
