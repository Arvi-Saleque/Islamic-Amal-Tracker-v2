import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:islamic_amal_tracker_v2/core/widgets/home_widget_data_contract.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/offline_prayer_calculator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/prayer_widget_engine_config.dart';

import 'prayer_widget_engine_test_data.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  const settings = PrayerTimeSettings(latitude: 23.8103, longitude: 90.4125);

  Map<String, Object?> build({bool jumuah = true}) {
    return buildPrayerWidgetEngineConfig(
      settings: settings,
      l10n: AppLocalizationsEn(),
      localeCode: 'en',
      snapshotTemplate: sampleSnapshotTemplate('en'),
      definitions: sampleDefinitions(),
      jumuahTrackingEnabled: jumuah,
    );
  }

  test('carries the schema version and the resolved calculation', () {
    final config = build();
    expect(config['schemaVersion'], prayerWidgetEngineSchemaVersion);
    expect(
      config['calculation'],
      OfflinePrayerCalculator.engineParameters(settings),
    );
  });

  test('window rules mirror the resolver constants', () {
    expect(build()['windowRules'], {
      'sunriseForbiddenMinutes':
          PrayerWindowResolver.sunriseForbiddenDuration.inMinutes,
      'ishraqMinutesAfterSunrise':
          PrayerWindowResolver.ishraqDurationAfterSunrise.inMinutes,
      'zawalMinutesBeforeDhuhr':
          PrayerWindowResolver.zawalBeforeDhuhr.inMinutes,
      'sunsetForbiddenMinutes':
          PrayerWindowResolver.sunsetForbiddenBeforeMaghrib.inMinutes,
    });
  });

  test('labels every window type', () {
    final labels = build()['labels']! as Map<String, Object?>;
    for (final type in PrayerWindowType.values) {
      expect(labels[type.name], isA<String>(), reason: type.name);
    }
    expect(labels['nightIsha'], isNotEmpty);
    expect(labels['none'], isNotEmpty);
  });

  test('has templates for the five fard prayers with their parts', () {
    final prayers = build()['prayers']! as Map<String, Object?>;
    expect(prayers.keys, ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']);

    List<String> partTypes(String key) => [
      for (final part
          in (prayers[key]! as Map<String, Object?>)['parts']! as List)
        (part as Map<String, Object?>)['type']! as String,
    ];
    expect(partTypes('fajr'), containsAll(['sunnah_before', 'fard']));
    expect(partTypes('isha'), containsAll(['fard', 'sunnah_after', 'witr']));
    expect(partTypes('asr'), ['fard']);
  });

  test('includes the Jumu\'ah template only when tracking is on', () {
    final jumuah = build()['jumuah']! as Map<String, Object?>;
    expect(jumuah['isJumuah'], isTrue);
    expect(build(jumuah: false).containsKey('jumuah'), isFalse);
  });

  test('is a private home-widget key', () {
    expect(
      HomeWidgetDataContract.privateDataKeys,
      contains(HomeWidgetDataContract.prayerEngineConfigKey),
    );
  });

  test('requires a location', () {
    expect(
      () => buildPrayerWidgetEngineConfig(
        settings: const PrayerTimeSettings(),
        l10n: AppLocalizationsEn(),
        localeCode: 'en',
        snapshotTemplate: sampleSnapshotTemplate('en'),
        definitions: sampleDefinitions(),
        jumuahTrackingEnabled: false,
      ),
      throwsStateError,
    );
  });
}
