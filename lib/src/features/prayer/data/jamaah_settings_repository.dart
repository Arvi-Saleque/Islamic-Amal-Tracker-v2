import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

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
  return JamaahSettingsRepository(database: ref.watch(appDatabaseProvider));
});

final jamaahSettingsProvider = StreamProvider<JamaahSettings>((ref) {
  return ref.watch(jamaahSettingsRepositoryProvider).watchJamaahSettings();
});

class JamaahSettingsRepository {
  JamaahSettingsRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  static const String _regularPrefix = 'prayer.jamaah.time.';
  static const String _overridePrefix = 'prayer.jamaah.override.time.';
  static const String _overrideDateKey = 'prayer.jamaah.override.date';

  Stream<JamaahSettings> watchJamaahSettings() {
    return _database
        .select(_database.appSettings)
        .watch()
        .map((rows) => _settingsFromRows(rows));
  }

  Future<JamaahSettings> getJamaahSettings() async {
    final rows = await _database.select(_database.appSettings).get();
    return _settingsFromRows(rows);
  }

  Future<void> saveRegularTime(String prayer, TimeOfDay? time) async {
    final key = '$_regularPrefix$prayer';
    if (time == null) {
      await (_database.delete(
        _database.appSettings,
      )..where((s) => s.key.equals(key))).go();
    } else {
      final value =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      await _database
          .into(_database.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: key,
              value: value,
              updatedAt: Value(DateTime.now()),
            ),
          );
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

    await _database.transaction(() async {
      await _database
          .into(_database.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: _overrideDateKey,
              value: dateStr,
              updatedAt: Value(DateTime.now()),
            ),
          );

      if (time == null) {
        await (_database.delete(
          _database.appSettings,
        )..where((s) => s.key.equals(overrideKey))).go();
      } else {
        final value =
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
        await _database
            .into(_database.appSettings)
            .insertOnConflictUpdate(
              AppSettingsCompanion.insert(
                key: overrideKey,
                value: value,
                updatedAt: Value(DateTime.now()),
              ),
            );
      }
    });
  }

  Future<void> clearOverrides() async {
    await _database.transaction(() async {
      await (_database.delete(_database.appSettings)..where(
            (s) =>
                s.key.equals(_overrideDateKey) |
                s.key.like('$_overridePrefix%'),
          ))
          .go();
    });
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
