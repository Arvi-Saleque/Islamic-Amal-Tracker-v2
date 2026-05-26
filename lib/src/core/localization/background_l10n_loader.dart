import 'dart:ui';

import '../database/app_database.dart';
import 'generated/app_localizations.dart';
import 'locale_controller.dart';

Future<AppLocalizations> loadBackgroundL10n(AppDatabase? db) async {
  String? langCode;

  if (db != null) {
    final setting = await (db.select(
      db.appSettings,
    )..where((s) => s.key.equals(appLocaleSettingKey))).getSingleOrNull();
    langCode = setting?.value;
  }

  final supportedCodes = AppLocalizations.supportedLocales
      .map((locale) => locale.languageCode)
      .toSet();
  final platformCode = PlatformDispatcher.instance.locale.languageCode;

  final effectiveCode = langCode != null && supportedCodes.contains(langCode)
      ? langCode
      : supportedCodes.contains(platformCode)
      ? platformCode
      : 'en';

  return AppLocalizations.delegate.load(Locale(effectiveCode));
}
