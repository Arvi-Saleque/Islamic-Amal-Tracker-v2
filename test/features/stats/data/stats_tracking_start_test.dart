import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/calendar_stats_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/day_detail_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/period_stats_repository.dart';

void main() {
  late AppDatabase database;
  late CalendarStatsRepository calendarRepository;
  late PeriodStatsRepository periodRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();

    calendarRepository = CalendarStatsRepository(database);
    periodRepository = PeriodStatsRepository(
      calendarStatsRepository: calendarRepository,
      dayDetailRepository: DayDetailRepository(database),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> insertPrayerLog({
    required String id,
    required DateTime date,
    required bool tracked,
  }) async {
    final timestamp = DateTime(date.year, date.month, date.day, 12);

    await database
        .into(database.prayerLogs)
        .insert(
          PrayerLogsCompanion.insert(
            id: id,
            prayerDate: DateTime(date.year, date.month, date.day),
            prayerName: PrayerName.fajr.value,
            fardRakat: 2,
            fardStatus: tracked
                ? Value(FardStatus.prayed.value)
                : const Value.absent(),
            loggedAt: tracked ? Value(timestamp) : const Value.absent(),
            completedAt: tracked ? Value(timestamp) : const Value.absent(),
            createdAt: Value(timestamp),
            updatedAt: Value(timestamp),
          ),
        );
  }

  group('period tracking start', () {
    test(
      'monthly report excludes days before the first actual tracked log',
      () async {
        await insertPrayerLog(
          id: 'first_tracked_prayer',
          date: DateTime(2025, 6, 30),
          tracked: true,
        );

        final report = await periodRepository.loadMonthly(
          DateTime(2025, 6, 30),
        );

        expect(report.startDate, DateTime(2025, 6));
        expect(report.endDate, DateTime(2025, 6, 30));
        expect(report.days, hasLength(30));
        expect(report.totalDays, 1);
      },
    );

    test(
      'the day after tracking starts is included in the denominator',
      () async {
        await insertPrayerLog(
          id: 'tracked_prayer_day_one',
          date: DateTime(2025, 6, 30),
          tracked: true,
        );
        await insertPrayerLog(
          id: 'tracked_prayer_day_two',
          date: DateTime(2025, 7, 1),
          tracked: true,
        );

        final report = await periodRepository.loadWeekly(DateTime(2025, 7, 1));

        expect(report.startDate, DateTime(2025, 6, 25));
        expect(report.endDate, DateTime(2025, 7, 1));
        expect(report.days, hasLength(7));
        expect(report.totalDays, 2);
      },
    );

    test(
      'an existing historical user keeps the full monthly denominator',
      () async {
        await insertPrayerLog(
          id: 'historical_month_start',
          date: DateTime(2025, 6),
          tracked: true,
        );
        await insertPrayerLog(
          id: 'historical_month_end',
          date: DateTime(2025, 6, 30),
          tracked: true,
        );

        final report = await periodRepository.loadMonthly(
          DateTime(2025, 6, 30),
        );

        expect(report.totalDays, 30);
      },
    );

    test(
      'an automatically created unlogged prayer row does not start tracking',
      () async {
        await insertPrayerLog(
          id: 'unlogged_placeholder',
          date: DateTime(2025, 6),
          tracked: false,
        );
        await insertPrayerLog(
          id: 'actual_first_log',
          date: DateTime(2025, 6, 30),
          tracked: true,
        );

        final earliestDate = await calendarRepository.loadEarliestTrackedDate();
        final report = await periodRepository.loadMonthly(
          DateTime(2025, 6, 30),
        );

        expect(earliestDate, DateTime(2025, 6, 30));
        expect(report.totalDays, 1);
      },
    );
  });
}
