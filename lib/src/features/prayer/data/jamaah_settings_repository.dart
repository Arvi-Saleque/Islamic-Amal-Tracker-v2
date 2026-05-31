import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/sync/sync_device_id_service.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/sync/sync_outbox_dao.dart';
import '../../../core/sync/sync_outbox_writer.dart';
import '../../settings/data/settings_repository.dart';

class JamaahSettings {
  final Map<String, TimeOfDay> regularTimes;
  final String? overrideDate;
  final Map<String, TimeOfDay> overrideTimes;

  const JamaahSettings({
    required this.regularTimes,
    required this.overrideDate,
    required this.overrideTimes,
  });

  TimeOfDay? getRegular(String prayer) => regularTimes[prayer];

  TimeOfDay? getOverride(DateTime date, String prayer) {
    if (overrideDate == null) return null;
    final dateStr = _formatDateStr(date);
    if (overrideDate == dateStr) {
      return overrideTimes[prayer];
    }
    return null;
  }

  TimeOfDay? getEffectiveTime(DateTime date, String prayer) {
    return getOverride(date, prayer) ?? getRegular(prayer);
  }

  static String _formatDateStr(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}

final jamaahSettingsRepositoryProvider = Provider<JamaahSettingsRepository>((
  ref,
) {
  return JamaahSettingsRepository(
    database: ref.watch(appDatabaseProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
  );
});

final jamaahSettingsProvider = StreamProvider<JamaahSettings>((ref) {
  return ref.watch(jamaahSettingsRepositoryProvider).watchJamaahSettings();
});

class JamaahSettingsRepository {
  JamaahSettingsRepository({
    required AppDatabase database,
    SettingsRepository? settingsRepository,
  }) : _database = database,
       _settingsRepository =
           settingsRepository ??
           SettingsRepository(
             database: database,
             outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
             deviceIdService: SyncDeviceIdService(SyncMetadataDao(database)),
           );

  final AppDatabase _database;
  final SettingsRepository _settingsRepository;

  static const String _regularPrefix = 'prayer.jamaah.time.';
  static const String _overridePrefix = 'prayer.jamaah.override.time.';
  static const String _overrideDateKey = 'prayer.jamaah.override.date';

  Stream<JamaahSettings> watchJamaahSettings() {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.deletedAt.isNull());
    return query.watch().map((rows) => _settingsFromRows(rows));
  }

  Future<JamaahSettings> getJamaahSettings() async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.deletedAt.isNull());
    final rows = await query.get();
    return _settingsFromRows(rows);
  }

  Future<void> saveRegularTime(String prayer, TimeOfDay? time) async {
    final key = '$_regularPrefix$prayer';
    if (time == null) {
      await _settingsRepository.clearSettingValue(key);
    } else {
      final value =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      await _settingsRepository.setSettingValue(key, value);
    }
  }

  Future<void> saveOverrideTime(
    DateTime date,
    String prayer,
    TimeOfDay? time,
  ) async {
    final dateStr =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final overrideKey = '$_overridePrefix$prayer';

    final setValues = <String, String>{_overrideDateKey: dateStr};
    final clearKeys = <String>[];

    if (time == null) {
      clearKeys.add(overrideKey);
    } else {
      setValues[overrideKey] =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }

    await _settingsRepository.updateSettingValuesAtomic(
      setValues: setValues,
      clearKeys: clearKeys,
    );
  }

  Future<void> clearOverrides() async {
    final query = _database.select(_database.appSettings)
      ..where(
        (s) =>
            (s.key.equals(_overrideDateKey) | s.key.like('$_overridePrefix%')) &
            s.deletedAt.isNull(),
      );
    final rows = await query.get();
    await _settingsRepository.clearSettingValuesAtomic(
      rows.map((row) => row.key),
    );
  }

  JamaahSettings _settingsFromRows(List<AppSetting> rows) {
    final regular = <String, TimeOfDay>{};
    final override = <String, TimeOfDay>{};
    String? overrideDate;

    for (final row in rows) {
      if (row.key.startsWith(_regularPrefix)) {
        final prayer = row.key.substring(_regularPrefix.length);
        final time = _parseTimeOfDay(row.value);
        if (time != null) regular[prayer] = time;
      } else if (row.key.startsWith(_overridePrefix)) {
        final prayer = row.key.substring(_overridePrefix.length);
        final time = _parseTimeOfDay(row.value);
        if (time != null) override[prayer] = time;
      } else if (row.key == _overrideDateKey) {
        overrideDate = row.value;
      }
    }

    return JamaahSettings(
      regularTimes: regular,
      overrideDate: overrideDate,
      overrideTimes: override,
    );
  }

  TimeOfDay? _parseTimeOfDay(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }
}
