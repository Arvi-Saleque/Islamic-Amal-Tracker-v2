import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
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
  return PrayerSettingsRepository(database: ref.watch(appDatabaseProvider));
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
  PrayerSettingsRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Stream<bool> watchJumuahTrackingEnabled() {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(_jumuahTrackingEnabledKey));

    return query.watchSingleOrNull().map((setting) => setting?.value == 'true');
  }

  Future<bool> getJumuahTrackingEnabled() async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(_jumuahTrackingEnabledKey));
    final setting = await query.getSingleOrNull();

    return setting?.value == 'true';
  }

  Future<void> setJumuahTrackingEnabled(bool enabled) {
    return _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: _jumuahTrackingEnabledKey,
            value: enabled ? 'true' : 'false',
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Stream<PrayerTimeSettings> watchPrayerTimeSettings() {
    return _database
        .select(_database.appSettings)
        .watch()
        .map((settings) => _prayerTimeSettingsFromRows(settings));
  }

  Future<PrayerTimeSettings> getPrayerTimeSettings() async {
    final settings = await _database.select(_database.appSettings).get();
    return _prayerTimeSettingsFromRows(settings);
  }

  Future<void> savePrayerTimeSettings(PrayerTimeSettings settings) async {
    final now = DateTime.now();
    final values = <String, String>{
      if (settings.latitude != null) _latitudeKey: '${settings.latitude}',
      if (settings.longitude != null) _longitudeKey: '${settings.longitude}',
      _locationLabelKey: (settings.locationLabel ?? '').trim(),
      _calculationMethodKey: settings.calculationMethod.name,
      _madhabKey: settings.madhab.name,
      _highLatitudeRuleKey: settings.highLatitudeRule.name,
    };

    await _database.batch((batch) {
      for (final entry in values.entries) {
        batch.insert(
          _database.appSettings,
          AppSettingsCompanion.insert(
            key: entry.key,
            value: entry.value,
            updatedAt: Value(now),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  Future<void> savePrayerLocation({
    required double latitude,
    required double longitude,
    required String locationLabel,
  }) async {
    final now = DateTime.now();
    final values = <String, String>{
      _latitudeKey: '$latitude',
      _longitudeKey: '$longitude',
      _locationLabelKey: locationLabel.trim(),
    };

    await _database.batch((batch) {
      for (final entry in values.entries) {
        batch.insert(
          _database.appSettings,
          AppSettingsCompanion.insert(
            key: entry.key,
            value: entry.value,
            updatedAt: Value(now),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }
}

PrayerTimeSettings _prayerTimeSettingsFromRows(List<AppSetting> rows) {
  final settingsByKey = {for (final row in rows) row.key: row.value};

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
