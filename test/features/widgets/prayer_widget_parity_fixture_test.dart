import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/offline_prayer_calculator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/prayer_widget_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/prayer_widget_engine_config.dart';

import 'prayer_widget_engine_test_data.dart';

/// The native home-screen widget calculates prayer windows itself (Kotlin,
/// adhan-java). `PrayerWidgetParityTest.kt` checks it against this fixture,
/// which is produced by the app's Dart engine — so both always agree.
///
/// After changing prayer calculation, window rules or the engine config,
/// regenerate it with:
///
///   UPDATE_PRAYER_PARITY_FIXTURE=1 flutter test \
///     test/features/widgets/prayer_widget_parity_fixture_test.dart
const fixturePath =
    'android/app/src/test/resources/prayer_widget_parity_fixture.json';

class _Case {
  const _Case(this.name, this.zoneId, this.offset, this.settings, this.dates);

  final String name;
  final String zoneId;
  final Duration offset;
  final PrayerTimeSettings settings;
  final List<DateTime> dates;
}

// Zones without DST, so a fixed offset describes them exactly.
final _cases = <_Case>[
  _Case(
    'dhaka_karachi_hanafi_bangladesh_offsets',
    'Asia/Dhaka',
    const Duration(hours: 6),
    const PrayerTimeSettings(latitude: 23.8103, longitude: 90.4125),
    [
      DateTime(2026, 3, 20),
      DateTime(2026, 6, 21),
      DateTime(2026, 10, 14),
      DateTime(2026, 12, 21),
    ],
  ),
  _Case(
    'riyadh_umm_al_qura_standard',
    'Asia/Riyadh',
    const Duration(hours: 3),
    const PrayerTimeSettings(
      latitude: 24.7136,
      longitude: 46.6753,
      calculationMethod: PrayerCalculationMethod.ummAlQura,
      madhab: PrayerMadhab.standard,
      offsets: PrayerTimeOffsets.none,
    ),
    [DateTime(2026, 1, 15), DateTime(2026, 7, 15)],
  ),
  _Case(
    'doha_qatar_angle_based',
    'Asia/Qatar',
    const Duration(hours: 3),
    const PrayerTimeSettings(
      latitude: 25.2854,
      longitude: 51.5310,
      calculationMethod: PrayerCalculationMethod.qatar,
      madhab: PrayerMadhab.standard,
      offsets: PrayerTimeOffsets.none,
    ),
    [DateTime(2026, 4, 10)],
  ),
  _Case(
    'moscow_mwl_high_latitude_seventh',
    'Europe/Moscow',
    const Duration(hours: 3),
    const PrayerTimeSettings(
      latitude: 55.7558,
      longitude: 37.6173,
      calculationMethod: PrayerCalculationMethod.muslimWorldLeague,
      madhab: PrayerMadhab.standard,
      highLatitudeRule: HighLatitudeRule.oneSeventh,
      offsets: PrayerTimeOffsets(maghrib: 3, isha: -2),
    ),
    [DateTime(2026, 6, 21), DateTime(2026, 12, 21)],
  ),
  _Case(
    'moscow_isna_angle_based',
    'Europe/Moscow',
    const Duration(hours: 3),
    const PrayerTimeSettings(
      latitude: 55.7558,
      longitude: 37.6173,
      calculationMethod: PrayerCalculationMethod.isna,
      highLatitudeRule: HighLatitudeRule.angleBased,
    ),
    [DateTime(2026, 6, 21)],
  ),
  _Case(
    'sao_paulo_gulf_interval',
    'America/Sao_Paulo',
    const Duration(hours: -3),
    const PrayerTimeSettings(
      latitude: -23.5505,
      longitude: -46.6333,
      calculationMethod: PrayerCalculationMethod.gulf,
      highLatitudeRule: HighLatitudeRule.middleOfNight,
    ),
    [DateTime(2026, 2, 1), DateTime(2026, 8, 1)],
  ),
];

String _wall(DateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-'
    '${dt.month.toString().padLeft(2, '0')}-'
    '${dt.day.toString().padLeft(2, '0')}T'
    '${dt.hour.toString().padLeft(2, '0')}:'
    '${dt.minute.toString().padLeft(2, '0')}';

String _hm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String _date(DateTime d) => _wall(d).substring(0, 10);

Map<String, Object?> _buildFixture() {
  final cases = <Map<String, Object?>>[];
  for (final c in _cases) {
    for (final date in c.dates) {
      final today = OfflinePrayerCalculator.forSettings(
        c.settings,
        date,
        utcOffset: c.offset,
      );
      final tomorrow = OfflinePrayerCalculator.forSettings(
        c.settings,
        DateTime(date.year, date.month, date.day + 1),
        utcOffset: c.offset,
      );
      const resolver = PrayerWindowResolver();
      cases.add({
        'name': '${c.name}_${_date(date)}',
        'zoneId': c.zoneId,
        'date': _date(date),
        'calculation': OfflinePrayerCalculator.engineParameters(c.settings),
        'times': {
          'fajr': _hm(today.fajr),
          'sunrise': _hm(today.sunrise),
          'dhuhr': _hm(today.dhuhr),
          'asr': _hm(today.asr),
          'maghrib': _hm(today.maghrib),
          'isha': _hm(today.isha),
        },
        'windows': [
          for (final window in resolver.resolveWindows(today, tomorrow))
            {
              'type': window.type.name,
              'start': _wall(window.startTime),
              'end': _wall(window.endTime),
            },
        ],
        'deadlines': {
          for (final entry
              in resolver.resolveFardDeadlines(today, tomorrow).entries)
            entry.key: _wall(entry.value),
        },
      });
    }
  }

  final samples = [
    const TimeOfDay(hour: 0, minute: 5),
    const TimeOfDay(hour: 4, minute: 42),
    const TimeOfDay(hour: 12, minute: 0),
    const TimeOfDay(hour: 17, minute: 37),
    const TimeOfDay(hour: 23, minute: 59),
  ];
  final timeFormats = <Map<String, Object?>>[];
  for (final (locale, l10n) in [
    ('en', AppLocalizationsEn()),
    ('bn', AppLocalizationsBn()),
  ]) {
    final config = buildPrayerWidgetEngineConfig(
      settings: const PrayerTimeSettings(latitude: 23.8103, longitude: 90.4125),
      l10n: l10n,
      localeCode: locale,
      snapshotTemplate: sampleSnapshotTemplate(locale),
      definitions: sampleDefinitions(),
      jumuahTrackingEnabled: true,
    );
    timeFormats.add({
      'locale': locale,
      'format': config['timeFormat'],
      'samples': [
        for (final t in samples)
          {
            'time': _hm(t),
            'formatted': AppTimeFormatter.formatDateTime(
              DateTime(2026, 10, 14, t.hour, t.minute),
              locale,
            ),
          },
      ],
    });
  }

  return {
    'generatedBy':
        'test/features/widgets/prayer_widget_parity_fixture_test.dart',
    'cases': cases,
    'timeFormats': timeFormats,
    // A real config as the app writes it, so the Kotlin parser is tested
    // against the actual JSON shape.
    'sampleEngineConfig': buildPrayerWidgetEngineConfig(
      settings: const PrayerTimeSettings(latitude: 23.8103, longitude: 90.4125),
      l10n: AppLocalizationsBn(),
      localeCode: 'bn',
      snapshotTemplate: sampleSnapshotTemplate('bn'),
      definitions: sampleDefinitions(),
      jumuahTrackingEnabled: true,
    ),
  };
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  test('native widget parity fixture matches the Dart prayer engine', () {
    const encoder = JsonEncoder.withIndent('  ');
    final expected = '${encoder.convert(_buildFixture())}\n';
    final file = File(fixturePath);

    if (Platform.environment['UPDATE_PRAYER_PARITY_FIXTURE'] == '1') {
      file.writeAsStringSync(expected);
      return;
    }

    expect(
      file.existsSync()
          ? file.readAsStringSync().replaceAll('\r\n', '\n')
          : null,
      expected,
      reason:
          'The Dart prayer engine changed. Regenerate the fixture with '
          'UPDATE_PRAYER_PARITY_FIXTURE=1 and run the Android unit tests '
          '(PrayerWidgetParityTest).',
    );
  });

  test('sample snapshot template stays a valid snapshot', () {
    final template = sampleSnapshotTemplate('en');
    expect(
      PrayerWidgetSnapshot.fromJson(template.toJson()).snapshotDateIso,
      template.snapshotDateIso,
    );
  });
}
