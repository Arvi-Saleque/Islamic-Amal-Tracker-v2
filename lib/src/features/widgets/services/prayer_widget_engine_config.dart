import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../prayer/data/offline_prayer_calculator.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/data/prayer_time_zone.dart';
import '../../prayer/domain/prayer_window_resolver.dart';
import '../models/prayer_widget_snapshot.dart';
import 'prayer_widget_snapshot_service.dart';

/// Bump when the JSON shape changes incompatibly; the native widget ignores
/// configs with a schema it does not understand.
const prayerWidgetEngineSchemaVersion = 1;

const _fardPrayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// Builds the self-contained input of the native prayer widget engine
/// (`widgets/prayer/NativePrayerSnapshotBuilder.kt` on Android).
///
/// With it the home-screen widget calculates and draws any day's prayer
/// windows on its own — with the very same algorithm (adhan), parameters,
/// window rules, labels and theme as the app — so it keeps working on days the
/// app is not opened. Everything that needs app logic is resolved here:
/// calculation-method presets become plain angles and minute adjustments,
/// and every label is pre-rendered in the user's language.
///
/// [snapshotTemplate] carries the theme colours and the static texts of a
/// regular snapshot; the widget copies it and fills in the day's prayers.
Map<String, Object?> buildPrayerWidgetEngineConfig({
  required PrayerTimeSettings settings,
  required AppLocalizations l10n,
  required String localeCode,
  required PrayerWidgetSnapshot snapshotTemplate,
  required List<PrayerDefinition> definitions,
  required bool jumuahTrackingEnabled,
}) {
  final timeFormat = DateFormat.jm(localeCode);
  final ampm = timeFormat.dateSymbols.AMPMS;

  Map<String, Object?> templatesFor(
    String prayerKey, {
    required String prayerLabel,
    required bool isJumuah,
    required int fardRakat,
    required int sunnahBeforeRakat,
    required int sunnahAfterRakat,
    required int witrRakat,
  }) {
    return {
      'label': prayerLabel,
      'isJumuah': isJumuah,
      'parts': [
        for (final part in prayerPartTemplates(
          l10n: l10n,
          prayerKey: prayerKey,
          prayerLabel: prayerLabel,
          isJumuah: isJumuah,
          fardRakat: fardRakat,
          sunnahBeforeRakat: sunnahBeforeRakat,
          sunnahAfterRakat: sunnahAfterRakat,
          witrRakat: witrRakat,
        ))
          part.toJson(),
      ],
    };
  }

  final prayers = <String, Object?>{};
  for (final definition in definitions) {
    if (!_fardPrayerKeys.contains(definition.prayerName)) continue;
    final type = PrayerWindowType.values.byName(definition.prayerName);
    prayers[definition.prayerName] = templatesFor(
      definition.prayerName,
      prayerLabel: prayerWidgetWindowLabel(l10n, type, definition.prayerName),
      isJumuah: false,
      fardRakat: definition.fardRakat,
      sunnahBeforeRakat: definition.sunnahBeforeRakat,
      sunnahAfterRakat: definition.sunnahAfterRakat,
      witrRakat: definition.witrRakat,
    );
  }

  return {
    'schemaVersion': prayerWidgetEngineSchemaVersion,
    'calculation': OfflinePrayerCalculator.engineParameters(settings),
    // The location's IANA zone; without it the widget uses the device zone.
    if (isKnownPrayerTimeZone(settings.timezone))
      'timezone': settings.timezone!.trim(),
    'windowRules': {
      'sunriseForbiddenMinutes':
          PrayerWindowResolver.sunriseForbiddenDuration.inMinutes,
      'ishraqMinutesAfterSunrise':
          PrayerWindowResolver.ishraqDurationAfterSunrise.inMinutes,
      'zawalMinutesBeforeDhuhr':
          PrayerWindowResolver.zawalBeforeDhuhr.inMinutes,
      'sunsetForbiddenMinutes':
          PrayerWindowResolver.sunsetForbiddenBeforeMaghrib.inMinutes,
    },
    'timeFormat': {
      'pattern': timeFormat.pattern,
      'amMarker': ampm[0],
      'pmMarker': ampm[1],
      'digits': AppNumberFormatter.localizeDigits('0123456789', localeCode),
    },
    'labels': {
      for (final type in PrayerWindowType.values)
        type.name: prayerWidgetWindowLabel(l10n, type, type.name),
      'nightIsha': prayerWidgetNightIshaLabel(l10n),
      'none': l10n.none,
      'shortLabels': {
        for (final key in _fardPrayerKeys)
          key: prayerWidgetShortLabel(l10n, key),
      },
    },
    'jumuahTrackingEnabled': jumuahTrackingEnabled,
    'prayers': prayers,
    if (jumuahTrackingEnabled)
      'jumuah': templatesFor(
        'dhuhr',
        prayerLabel: l10n.jumuah,
        isJumuah: true,
        fardRakat: PrayerRepository.jumuahFardRakat,
        sunnahBeforeRakat: PrayerRepository.jumuahSunnahBeforeRakat,
        sunnahAfterRakat: PrayerRepository.jumuahSunnahAfterRakat,
        witrRakat: 0,
      ),
    'snapshotTemplate': snapshotTemplate.toJson(),
  };
}
