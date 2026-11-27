import 'dart:ui';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'generated/app_localizations.dart';
import 'locale_controller.dart';

/// The app language for work done outside the UI (notifications, native
/// reminder screens): the saved choice, else what the app shows without
/// one ([defaultAppLocale], Bangla). A cleared choice (a deleted row) counts
/// as none, as in the app. The phone's language is not used: a new install
/// showed Bangla in the app but English on its reminders (QA 2026-11-24).
Future<AppLocalizations> loadBackgroundL10n(AppDatabase? db) async {
  String? langCode;

  if (db != null) {
    final setting =
        await (db.select(db.appSettings)..where(
              (s) => s.key.equals(appLocaleSettingKey) & s.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    langCode = setting?.value;
  }

  final supportedCodes = AppLocalizations.supportedLocales
      .map((locale) => locale.languageCode)
      .toSet();
  final effectiveCode = langCode != null && supportedCodes.contains(langCode)
      ? langCode
      : defaultAppLocale.languageCode;

  return AppLocalizations.delegate.load(Locale(effectiveCode));
}
