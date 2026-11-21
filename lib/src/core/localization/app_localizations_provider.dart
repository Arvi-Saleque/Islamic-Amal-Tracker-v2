import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'generated/app_localizations.dart';
import 'locale_controller.dart';

final appLocalizationsProvider = Provider<AppLocalizations>((ref) {
  final locale = ref.watch(localeControllerProvider) ?? defaultAppLocale;
  return lookupAppLocalizations(locale);
});
