import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import 'prayer_time_models.dart';

final prayerTimeCacheRepositoryProvider = Provider<PrayerTimeCacheRepository>((
  ref,
) {
  return PrayerTimeCacheRepository(ref.watch(appDatabaseProvider));
});

class PrayerTimeCacheRepository {
  PrayerTimeCacheRepository(this._database);

  final AppDatabase _database;

  Future<DailyPrayerTimes?> getCachedPrayerTime({
    required DateTime date,
    required PrayerTimeSettings settings,
  }) async {
    if (settings.latitude == null || settings.longitude == null) {
      return null;
    }

    final lat = double.parse(settings.latitude!.toStringAsFixed(6));
    final lng = double.parse(settings.longitude!.toStringAsFixed(6));
    final dateOnly = DateTime(date.year, date.month, date.day);

    final query = _database.select(_database.prayerTimeCaches)
      ..where((t) => t.date.equals(dateOnly))
      ..where((t) => t.latitude.equals(lat))
      ..where((t) => t.longitude.equals(lng))
      ..where(
        (t) => t.calculationMethod.equals(settings.calculationMethod.name),
      )
      ..where((t) => t.madhab.equals(settings.madhab.name))
      ..where((t) => t.highLatitudeRule.equals(settings.highLatitudeRule.name));

    final row = await query.getSingleOrNull();
    if (row == null) {
      return null;
    }

    return _mapRowToModel(row);
  }

  Future<int> getFutureCachedDaysCount({
    required DateTime fromDate,
    required PrayerTimeSettings settings,
  }) async {
    if (settings.latitude == null || settings.longitude == null) {
      return 0;
    }

    final lat = double.parse(settings.latitude!.toStringAsFixed(6));
    final lng = double.parse(settings.longitude!.toStringAsFixed(6));
    final dateOnly = DateTime(fromDate.year, fromDate.month, fromDate.day);

    final query = _database.select(_database.prayerTimeCaches)
      ..where((t) => t.date.isBiggerOrEqualValue(dateOnly))
      ..where((t) => t.latitude.equals(lat))
      ..where((t) => t.longitude.equals(lng))
      ..where(
        (t) => t.calculationMethod.equals(settings.calculationMethod.name),
      )
      ..where((t) => t.madhab.equals(settings.madhab.name))
      ..where((t) => t.highLatitudeRule.equals(settings.highLatitudeRule.name));

    final rows = await query.get();
    return rows.length;
  }

  Future<bool> hasAnyCachedTimes() async {
    final query = _database.select(_database.prayerTimeCaches)..limit(1);
    final rows = await query.get();
    return rows.isNotEmpty;
  }

  Future<bool> hasContiguousCachedRange({
    required DateTime fromDate,
    required int days,
    required PrayerTimeSettings settings,
  }) async {
    if (settings.latitude == null || settings.longitude == null) {
      return false;
    }

    final lat = double.parse(settings.latitude!.toStringAsFixed(6));
    final lng = double.parse(settings.longitude!.toStringAsFixed(6));
    final dateOnly = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final endDateOnly = dateOnly.add(Duration(days: days - 1));

    final query = _database.select(_database.prayerTimeCaches)
      ..where((t) => t.date.isBetweenValues(dateOnly, endDateOnly))
      ..where((t) => t.latitude.equals(lat))
      ..where((t) => t.longitude.equals(lng))
      ..where(
        (t) => t.calculationMethod.equals(settings.calculationMethod.name),
      )
      ..where((t) => t.madhab.equals(settings.madhab.name))
      ..where((t) => t.highLatitudeRule.equals(settings.highLatitudeRule.name));

    final rows = await query.get();
    return rows.length == days;
  }

  Future<void> savePrayerTimes(
    List<DailyPrayerTimes> list,
    PrayerTimeSettings settings,
  ) async {
    if (settings.latitude == null || settings.longitude == null) {
      return;
    }

    final lat = double.parse(settings.latitude!.toStringAsFixed(6));
    final lng = double.parse(settings.longitude!.toStringAsFixed(6));

    await _database.batch((batch) {
      for (final times in list) {
        batch.insert(
          _database.prayerTimeCaches,
          PrayerTimeCachesCompanion.insert(
            date: DateTime(times.date.year, times.date.month, times.date.day),
            latitude: lat,
            longitude: lng,
            calculationMethod: settings.calculationMethod.name,
            madhab: settings.madhab.name,
            highLatitudeRule: settings.highLatitudeRule.name,
            timezone: times.timezone,
            methodName: times.methodName,
            fajr: _formatTimeOfDay(times.fajr),
            sunrise: _formatTimeOfDay(times.sunrise),
            dhuhr: _formatTimeOfDay(times.dhuhr),
            asr: _formatTimeOfDay(times.asr),
            maghrib: _formatTimeOfDay(times.maghrib),
            isha: _formatTimeOfDay(times.isha),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  DailyPrayerTimes _mapRowToModel(PrayerTimeCache row) {
    return DailyPrayerTimes(
      date: row.date,
      fajr: _parseTimeStr(row.fajr),
      sunrise: _parseTimeStr(row.sunrise),
      dhuhr: _parseTimeStr(row.dhuhr),
      asr: _parseTimeStr(row.asr),
      maghrib: _parseTimeStr(row.maghrib),
      isha: _parseTimeStr(row.isha),
      timezone: row.timezone,
      methodName: row.methodName,
    );
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  TimeOfDay _parseTimeStr(String value) {
    final parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
}
