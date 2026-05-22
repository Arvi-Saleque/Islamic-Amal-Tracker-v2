import 'package:flutter/material.dart';
import '../../features/prayer/data/prayer_time_models.dart';
import '../../features/prayer/data/prayer_settings_saver.dart';
import '../localization/generated/app_localizations.dart';

class PrayerSettingsLocalizer {
  static String methodLabel(
    BuildContext context,
    PrayerCalculationMethod method,
  ) {
    final l10n = AppLocalizations.of(context);
    switch (method) {
      case PrayerCalculationMethod.karachi:
        return l10n.prayerMethodKarachi;
      case PrayerCalculationMethod.isna:
        return l10n.prayerMethodIsna;
      case PrayerCalculationMethod.muslimWorldLeague:
        return l10n.prayerMethodMuslimWorldLeague;
      case PrayerCalculationMethod.ummAlQura:
        return l10n.prayerMethodUmmAlQura;
      case PrayerCalculationMethod.egyptian:
        return l10n.prayerMethodEgyptian;
      case PrayerCalculationMethod.gulf:
        return l10n.prayerMethodGulf;
      case PrayerCalculationMethod.kuwait:
        return l10n.prayerMethodKuwait;
      case PrayerCalculationMethod.qatar:
        return l10n.prayerMethodQatar;
      case PrayerCalculationMethod.singapore:
        return l10n.prayerMethodSingapore;
      case PrayerCalculationMethod.turkey:
        return l10n.prayerMethodTurkey;
      case PrayerCalculationMethod.dubai:
        return l10n.prayerMethodDubai;
    }
  }

  static String madhabLabel(BuildContext context, PrayerMadhab madhab) {
    final l10n = AppLocalizations.of(context);
    switch (madhab) {
      case PrayerMadhab.standard:
        return l10n.prayerMadhabStandard;
      case PrayerMadhab.hanafi:
        return l10n.prayerMadhabHanafi;
    }
  }

  static String highLatitudeRuleLabel(
    BuildContext context,
    HighLatitudeRule rule,
  ) {
    final l10n = AppLocalizations.of(context);
    switch (rule) {
      case HighLatitudeRule.middleOfNight:
        return l10n.prayerRuleMiddleOfNight;
      case HighLatitudeRule.oneSeventh:
        return l10n.prayerRuleOneSeventh;
      case HighLatitudeRule.angleBased:
        return l10n.prayerRuleAngleBased;
    }
  }

  static String errorLabel(
    BuildContext context,
    PrayerSettingsSaveErrorType errorType,
  ) {
    final l10n = AppLocalizations.of(context);
    switch (errorType) {
      case PrayerSettingsSaveErrorType.internetRequired:
        return l10n.prayerSettingsErrorInternetRequired;
      case PrayerSettingsSaveErrorType.prefetchFailed:
        return l10n.prayerSettingsErrorPrefetchFailed;
      case PrayerSettingsSaveErrorType.unknown:
        return l10n.prayerSettingsErrorUnknown;
    }
  }
}
