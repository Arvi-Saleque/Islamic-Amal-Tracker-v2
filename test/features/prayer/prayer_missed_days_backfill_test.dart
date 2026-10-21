import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_missed_days_backfill.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';

import '../../helpers/prayer_repository_test_factory.dart';

DailyPrayerTimes _times(PrayerTimeSettings _, DateTime date) {
  return DailyPrayerTimes(
    date: DateTime(date.year, date.month, date.day),
    fajr: const TimeOfDay(hour: 5, minute: 0),
    sunrise: const TimeOfDay(hour: 6, minute: 0),
    dhuhr: const TimeOfDay(hour: 12, minute: 0),
    asr: const TimeOfDay(hour: 15, minute: 0),
    maghrib: const TimeOfDay(hour: 18, minute: 0),
    isha: const TimeOfDay(hour: 20, minute: 0),
    timezone: '', // device clock
    methodName: 'Test',
  );
}

const _dhaka = PrayerTimeSettings(latitude: 23.8103, longitude: 90.4125);

void main() {
  late AppDatabase database;
  late PrayerRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestPrayerRepository(database: database);
    await database.seedInitialData();
  });

  tearDown(() => database.close());

  Future<List<String>> fardStatuses(DateTime date) async {
    final logs = await repository.getPrayerLogsForDate(date);
    return logs.map((log) => log.fardStatus).toList();
  }

  test('new users with no earlier logs get nothing back-filled', () async {
    final filled = await backfillMissedPrayerDays(
      repository: repository,
      settings: _dhaka,
      now: DateTime(2026, 5, 14, 10),
      calculateTimes: _times,
    );
    expect(filled, 0);
    expect(
      await repository.getPrayerLogsForDate(DateTime(2026, 5, 13)),
      isEmpty,
    );
  });

  test('unopened days between the last log and today become qaza', () async {
    final lastOpened = DateTime(2026, 5, 10);
    await repository.ensurePrayerLogsForDate(lastOpened);
    final fajr = (await repository.getPrayerLogsForDate(
      lastOpened,
    )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);
    await repository.updateFardStatus(
      prayerLogId: fajr.id,
      fardStatus: FardStatus.prayed,
    );

    final filled = await backfillMissedPrayerDays(
      repository: repository,
      settings: _dhaka,
      now: DateTime(2026, 5, 14, 10),
      calculateTimes: _times,
    );

    expect(filled, 3); // 11, 12, 13 May
    for (final day in [11, 12, 13]) {
      final statuses = await fardStatuses(DateTime(2026, 5, day));
      expect(statuses, hasLength(5), reason: 'May $day');
      expect(
        statuses,
        everyElement(FardStatus.missed.value),
        reason: 'May $day',
      );
    }
    // The last opened day keeps what the user marked, and its prayers
    // after the app was last opened (that morning) become qaza too.
    final lastDay = await repository.getPrayerLogsForDate(lastOpened);
    for (final log in lastDay) {
      expect(
        log.fardStatus,
        log.prayerName == PrayerName.fajr.value
            ? FardStatus.prayed.value
            : FardStatus.missed.value,
        reason: log.prayerName,
      );
    }
    // Today is not touched by the back-fill.
    expect(
      await repository.getPrayerLogsForDate(DateTime(2026, 5, 14)),
      isEmpty,
    );

    // Running again changes nothing.
    final again = await backfillMissedPrayerDays(
      repository: repository,
      settings: _dhaka,
      now: DateTime(2026, 5, 14, 11),
      calculateTimes: _times,
    );
    expect(again, 0);
  });

  test('back-fill is capped to protect against a wrong clock', () async {
    await repository.ensurePrayerLogsForDate(DateTime(2026, 1, 1));

    final filled = await backfillMissedPrayerDays(
      repository: repository,
      settings: _dhaka,
      now: DateTime(2026, 5, 14, 10),
      calculateTimes: _times,
      maxDays: 5,
    );

    expect(filled, 5); // 9–13 May only
    expect(
      await repository.getPrayerLogsForDate(DateTime(2026, 5, 8)),
      isEmpty,
    );
    expect(
      await fardStatuses(DateTime(2026, 5, 9)),
      everyElement(FardStatus.missed.value),
    );
  });

  test('does nothing without a prayer location', () async {
    await repository.ensurePrayerLogsForDate(DateTime(2026, 5, 10));
    final filled = await backfillMissedPrayerDays(
      repository: repository,
      settings: const PrayerTimeSettings(),
      now: DateTime(2026, 5, 14, 10),
      calculateTimes: _times,
    );
    expect(filled, 0);
  });
}
