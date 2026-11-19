import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/day_detail_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/period_stats_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../helpers/tracker_repository_test_factory.dart';

void main() {
  group('D3: a count without a target uses the item\'s target for today', () {
    final today = DateTime(2026, 10, 21);

    test('today follows the item, an earlier day keeps its log target', () {
      expect(
        defaultDhikrTargetCount(
          logDate: today,
          today: today,
          itemTarget: 100,
          logTarget: 33,
        ),
        100,
      );
      expect(
        defaultDhikrTargetCount(
          logDate: DateTime(2026, 10, 20),
          today: today,
          itemTarget: 100,
          logTarget: 33,
        ),
        33,
      );
      // Target removed from the item: no cap today.
      expect(
        defaultDhikrTargetCount(
          logDate: today,
          today: today,
          itemTarget: null,
          logTarget: 33,
        ),
        isNull,
      );
    });
  });

  group('dhikr counts in the repository', () {
    late AppDatabase database;
    late TrackerRepository repository;
    late String itemId;
    final today = DateTime.now();

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      repository = buildTestTrackerRepository(database: database);
      await database.seedInitialData();
      final category = (await repository.getCategories(
        TrackerSection.dhikr,
      )).first;
      itemId = await repository.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: category.id,
        title: 'Subhanallah',
        trackerType: TrackerType.counter,
        targetValue: 33,
        unit: 'count',
        iconKey: 'repeat',
        colorToken: 'dhikr',
      );
    });

    tearDown(() async {
      await database.close();
    });

    Future<DhikrLog> todayLog() async =>
        (await database.select(database.dhikrLogs).get()).single;

    Future<void> setItemTarget(double? target) {
      return (database.update(database.trackerItems)
            ..where((row) => row.id.equals(itemId)))
          .write(TrackerItemsCompanion(targetValue: Value(target)));
    }

    test('D3: widget taps after raising the target are not lost', () async {
      await repository.addDhikrCount(
        trackerItemId: itemId,
        date: today,
        amount: 33,
        targetCount: 33,
      );
      await setItemTarget(100);

      // A widget / reminder event passes no target.
      await repository.addDhikrCount(
        trackerItemId: itemId,
        date: today,
        amount: 10,
      );

      final log = await todayLog();
      expect(log.completedCount, 43);
      expect(log.targetCount, 100);
    });

    test('D3: the first event of the day knows the target', () async {
      await repository.addDhikrCount(
        trackerItemId: itemId,
        date: today,
        amount: 40,
      );
      final log = await todayLog();
      expect(log.targetCount, 33);
      expect(log.completedCount, 33);
      expect(log.completedAt, isNotNull);
    });

    test('D4: adding never lowers a count above a lowered target', () async {
      await setItemTarget(100);
      await repository.addDhikrCount(
        trackerItemId: itemId,
        date: today,
        amount: 50,
        targetCount: 100,
      );

      await repository.addDhikrCount(
        trackerItemId: itemId,
        date: today,
        amount: 1,
        targetCount: 33,
      );

      expect((await todayLog()).completedCount, 50);
    });
  });

  group('S4: an item archived today', () {
    late AppDatabase database;
    late TrackerRepository repository;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      repository = buildTestTrackerRepository(database: database);
      await database.seedInitialData();
    });

    tearDown(() async {
      await database.close();
    });

    test('no longer counts for today in the stats, like the tracker', () async {
      final category = (await repository.getCategories(
        TrackerSection.dailyAmal,
      )).first;
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Archived today',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      await repository.archiveTrackerItem(itemId);

      final report = await DayDetailRepository(
        database,
      ).loadDay(DateTime.now());
      expect(
        report.amals.map((amal) => amal.trackerItemId),
        isNot(contains(itemId)),
      );
    });
  });

  group('S2: the current streak can start before the period', () {
    CalendarDaySummary day(DateTime date, double progress) =>
        CalendarDaySummary(
          date: date,
          overallProgress: progress,
          completedCount: 1,
          targetCount: 1,
          partialCount: 0,
          missedCount: 0,
          notMarkedCount: 0,
          prayerCompletedCount: 0,
          prayerTargetCount: 0,
          prayerScore: 0,
          amalCompletedCount: 1,
          amalTargetCount: 1,
          dhikrCompletedTotal: 0,
          dhikrTargetTotal: 0,
          dhikrAverageProgress: 0,
          readingCompletedTotal: 0,
          readingTargetTotal: 0,
          readingCompletedPlanCount: 0,
          readingTotalPlanCount: 0,
          readingAverageProgress: 0,
          reflectionPositiveCount: 0,
          reflectionTotalCount: 0,
          kazaCompletedCount: 0,
          hasAnyActivity: true,
          hasAnyRecord: true,
          hasPrivateReflection: false,
        );

    PeriodStatsReport report(
      DateTime start,
      DateTime end,
      int streak,
      List<CalendarDaySummary> days,
    ) => PeriodStatsReport(
      startDate: start,
      endDate: end,
      days: days,
      overallProgress: 1,
      activeDays: days.length,
      totalDays: days.length,
      completedCount: 0,
      targetCount: 0,
      partialCount: 0,
      missedCount: 0,
      currentStreak: streak,
      bestStreak: streak,
      sectionProgress: const {},
      hasMeaningfulStatsData: true,
    );

    test('a streak over the whole month so far reaches its start', () {
      final now = DateTime(2026, 10, 3, 20);
      final days = [
        day(DateTime(2026, 10, 1), 1),
        day(DateTime(2026, 10, 2), 1),
        day(DateTime(2026, 10, 3), 0.9),
      ];
      expect(
        currentStreakReachesPeriodStart(
          report(DateTime(2026, 10, 1), DateTime(2026, 10, 31), 3, days),
          now: now,
        ),
        isTrue,
      );
    });

    test('today not done yet still lets yesterday\'s streak reach back', () {
      final now = DateTime(2026, 10, 3, 9);
      final days = [
        day(DateTime(2026, 10, 1), 1),
        day(DateTime(2026, 10, 2), 1),
        day(DateTime(2026, 10, 3), 0.2),
      ];
      expect(
        currentStreakReachesPeriodStart(
          report(DateTime(2026, 10, 1), DateTime(2026, 10, 31), 2, days),
          now: now,
        ),
        isTrue,
      );
    });

    test('a streak that broke inside the period stays as it is', () {
      final now = DateTime(2026, 10, 3, 20);
      final days = [
        day(DateTime(2026, 10, 1), 0.1),
        day(DateTime(2026, 10, 2), 1),
        day(DateTime(2026, 10, 3), 1),
      ];
      expect(
        currentStreakReachesPeriodStart(
          report(DateTime(2026, 10, 1), DateTime(2026, 10, 31), 2, days),
          now: now,
        ),
        isFalse,
      );
    });
  });
}
