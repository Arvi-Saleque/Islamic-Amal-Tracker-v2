import 'package:flutter/material.dart';
import '../../features/prayer/domain/prayer_window_resolver.dart';
import '../localization/generated/app_localizations.dart';

class PrayerNameLocalizer {
  static String localize(BuildContext context, String rawName) {
    return localizeWithL10n(AppLocalizations.of(context), rawName);
  }

  static String localizeWithL10n(
    AppLocalizations l10n,
    String rawName, {
    bool jumuah = false,
  }) {
    if (jumuah && rawName.toLowerCase() == 'dhuhr') return l10n.jumuah;
    switch (rawName.toLowerCase()) {
      case 'tahajjud (best time)':
        return l10n.prayerWindowTahajjudBest;
      case 'tahajjud / night':
        return l10n.prayerWindowTahajjudNight;
      case 'fajr':
        return l10n.prayerFajr;
      case 'forbidden sunrise':
        return l10n.prayerWindowForbiddenSunrise;
      case 'ishraq / nafl':
        return l10n.prayerWindowIshraq;
      case 'chasht / duha':
        return l10n.prayerWindowChasht;
      case 'forbidden zawal':
        return l10n.prayerWindowForbiddenZawal;
      case 'dhuhr':
        return l10n.prayerDhuhr;
      case 'asr':
        return l10n.prayerAsr;
      case 'forbidden sunset':
        return l10n.prayerWindowForbiddenSunset;
      case 'maghrib':
        return l10n.prayerMaghrib;
      case 'isha':
        return l10n.prayerIsha;
      case 'jumuah':
        return l10n.jumuah;
      default:
        return rawName;
    }
  }

  static String localizeWindowType(
    BuildContext context,
    PrayerWindowType type,
  ) {
    return localizeWindowTypeWithL10n(AppLocalizations.of(context), type);
  }

  /// [localizeWindowType], but Dhuhr is "জুমুয়া" when [jumuah] (a
  /// brother's Friday).
  static String localizeWindowTypeOn(
    BuildContext context,
    PrayerWindowType type, {
    required bool jumuah,
  }) {
    final l10n = AppLocalizations.of(context);
    if (jumuah && type == PrayerWindowType.dhuhr) return l10n.jumuah;
    return localizeWindowTypeWithL10n(l10n, type);
  }

  static String localizeWindowTypeWithL10n(
    AppLocalizations l10n,
    PrayerWindowType type, {
    bool jumuah = false,
  }) {
    if (jumuah && type == PrayerWindowType.dhuhr) return l10n.jumuah;
    switch (type) {
      case PrayerWindowType.fajr:
        return l10n.prayerFajr;
      case PrayerWindowType.forbiddenSunrise:
        return l10n.prayerWindowForbiddenSunrise;
      case PrayerWindowType.ishraq:
        return l10n.prayerWindowIshraq;
      case PrayerWindowType.chasht:
        return l10n.prayerWindowChasht;
      case PrayerWindowType.forbiddenZawal:
        return l10n.prayerWindowForbiddenZawal;
      case PrayerWindowType.dhuhr:
        return l10n.prayerDhuhr;
      case PrayerWindowType.asr:
        return l10n.prayerAsr;
      case PrayerWindowType.forbiddenSunset:
        return l10n.prayerWindowForbiddenSunset;
      case PrayerWindowType.maghrib:
        return l10n.prayerMaghrib;
      case PrayerWindowType.isha:
        return l10n.prayerIsha;
      case PrayerWindowType.tahajjudNight:
        return l10n.prayerWindowTahajjudNight;
    }
  }
}
