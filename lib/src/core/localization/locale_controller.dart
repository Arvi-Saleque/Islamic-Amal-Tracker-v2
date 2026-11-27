import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/data/settings_repository.dart';
import '../sync/sync_write_identity.dart';

const appLocaleSettingKey = 'app.locale';

/// The app's language when none is chosen: Bangla, whatever the phone's
/// language (the user's decision, 2026-11-21; before, the phone's).
///
/// The choice is kept on this phone only (deviceOnlySettingKeys): it is not
/// synced, and nothing but the user's own pick changes it.
const defaultAppLocale = Locale('bn');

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
          state = defaultAppLocale;
        } else {
          state = Locale(localeCode);
        }
      },
    );

    unawaited(_loadSavedLocale());
    return defaultAppLocale;
  }

  /// Clears the chosen language: the app is in [defaultAppLocale] again.
  /// (The old "phone's language" choice; the name is kept.)
  Future<void> useSystemLocale() async {
    await ref.read(localeSettingsRepositoryProvider).clearLocaleCode();
    if (_disposed) return;
    state = defaultAppLocale;
  }

  Future<void> setLocale(Locale locale) async {
    await ref
        .read(localeSettingsRepositoryProvider)
        .setLocaleCode(locale.languageCode);
    if (_disposed) return;
    state = locale;
  }

  Future<void> _loadSavedLocale() async {
    final repository = ref.read(localeSettingsRepositoryProvider);
    final localeCode = await repository.getLocaleCode();
    if (_disposed) return;
    // No saved choice: Bangla. The phone's language is not saved for
    // anyone any more: in 2.3.0/2.3.1 a new install on an English phone
    // finished onboarding in Bangla without touching the language step,
    // then opened in English the next time (Play review, 2026-11).
    if (localeCode != null && localeCode.isNotEmpty) {
      state = Locale(localeCode);
    }
  }
}
