import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../settings/data/settings_repository.dart';
import 'prayer_time_models.dart';

const _jumuahTrackingEnabledKey = 'prayer.jumuah_tracking_enabled';
const _latitudeKey = 'prayer.time.latitude';
const _longitudeKey = 'prayer.time.longitude';
const _locationLabelKey = 'prayer.time.location_label';
const _calculationMethodKey = 'prayer.time.calculation_method';
const _madhabKey = 'prayer.time.madhab';
const _highLatitudeRuleKey = 'prayer.time.high_latitude_rule';

final prayerSettingsRepositoryProvider = Provider<PrayerSettingsRepository>((
  ref,
) {
  return PrayerSettingsRepository(
    database: ref.watch(appDatabaseProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
  );
});

final jumuahTrackingEnabledProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(prayerSettingsRepositoryProvider)
      .watchJumuahTrackingEnabled();
});

final prayerTimeSettingsProvider = StreamProvider<PrayerTimeSettings>((ref) {
  return ref.watch(prayerSettingsRepositoryProvider).watchPrayerTimeSettings();
});

class PrayerSettingsRepository {
  PrayerSettingsRepository({
    required AppDatabase database,
    required SettingsRepository settingsRepository,
  }) : _database = database,
       _settingsRepository = settingsRepository;

  final AppDatabase _database;
  final SettingsRepository _settingsRepository;

  Stream<bool> watchJumuahTrackingEnabled() {
    final query = _database.select(_database.appSettings)
      ..where(
        (setting) =>
            setting.key.equals(_jumuahTrackingEnabledKey) &
            setting.deletedAt.isNull(),
      );

    return query.watchSingleOrNull().map((setting) => setting?.value == 'true');
  }

  Future<bool> getJumuahTrackingEnabled() async {
    return await _settingsRepository.getSettingValue(
          _jumuahTrackingEnabledKey,
        ) ==
        'true';
  }

  Future<void> setJumuahTrackingEnabled(bool enabled) {
    return _settingsRepository.setSettingValue(
      _jumuahTrackingEnabledKey,
      enabled ? 'true' : 'false',
    );
  }

  Stream<PrayerTimeSettings> watchPrayerTimeSettings() {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.deletedAt.isNull());
    return query.watch().map(
      (settings) => _prayerTimeSettingsFromRows(settings),
    );
  }

  Future<PrayerTimeSettings> getPrayerTimeSettings() async {
    final settings = await _settingsRepository.getAllSettingValues();
    return _prayerTimeSettingsFromMap(settings);
  }

  Future<void> savePrayerTimeSettings(PrayerTimeSettings settings) async {
    final values = <String, String>{
      if (settings.latitude != null) _latitudeKey: '${settings.latitude}',
      if (settings.longitude != null) _longitudeKey: '${settings.longitude}',
      _locationLabelKey: (settings.locationLabel ?? '').trim(),
      _calculationMethodKey: settings.calculationMethod.name,
      _madhabKey: settings.madhab.name,
      _highLatitudeRuleKey: settings.highLatitudeRule.name,
    };

    await _settingsRepository.setSettingValuesAtomic(values);
  }

  Future<void> savePrayerLocation({
    required double latitude,
    required double longitude,
    required String locationLabel,
  }) async {
    final values = <String, String>{
      _latitudeKey: '$latitude',
      _longitudeKey: '$longitude',
      _locationLabelKey: locationLabel.trim(),
    };

    await _settingsRepository.setSettingValuesAtomic(values);
  }
}

PrayerTimeSettings _prayerTimeSettingsFromRows(List<AppSetting> rows) {
  return _prayerTimeSettingsFromMap({
    for (final row in rows) row.key: row.value,
  });
}

PrayerTimeSettings _prayerTimeSettingsFromMap(
  Map<String, String> settingsByKey,
) {
  return PrayerTimeSettings(
    latitude: double.tryParse(settingsByKey[_latitudeKey] ?? ''),
    longitude: double.tryParse(settingsByKey[_longitudeKey] ?? ''),
    locationLabel: settingsByKey[_locationLabelKey],
    calculationMethod: PrayerCalculationMethod.fromName(
      settingsByKey[_calculationMethodKey],
    ),
    madhab: PrayerMadhab.fromName(settingsByKey[_madhabKey]),
    highLatitudeRule: HighLatitudeRule.fromName(
      settingsByKey[_highLatitudeRuleKey],
    ),
  );
}
