import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/coalesced_reload.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/day_detail_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/period_stats_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';

CalendarDaySummary _day(DateTime date, double progress) {
  return CalendarDaySummary(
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
    amalCompletedCount: 0,
    amalTargetCount: 0,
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
}

void main() {
  group('coalescedReloads', () {
    test('a burst of changes during a load costs one more load', () async {
      final changes = StreamController<Object?>.broadcast();
      var loads = 0;
      final gate = Completer<void>();
      final stream = coalescedReloads<int>(changes.stream, () async {
        loads++;
        if (loads == 2) await gate.future;
        return loads;
      });
      final values = <int>[];
      final sub = stream.listen(values.add);
      await pumpEventQueue();
      expect(values, [1]);

      changes.add(null); // starts load 2, held open
      await pumpEventQueue();
      for (var i = 0; i < 10; i++) {
        changes.add(null);
      }
      await pumpEventQueue(); // all ten arrive while load 2 runs
      gate.complete();
      await pumpEventQueue();

      expect(loads, 3);
      expect(values, [1, 2, 3]);
      await sub.cancel();
      await changes.close();
    });

    test('one change reloads at once', () async {
      final changes = StreamController<Object?>.broadcast();
      var loads = 0;
      final values = <int>[];
      final sub = coalescedReloads<int>(
        changes.stream,
        () async => ++loads,
      ).listen(values.add);
      await pumpEventQueue();
      changes.add(null);
      await pumpEventQueue();
      expect(values, [1, 2]);
      await sub.cancel();
      await changes.close();
    });
  });

  group('averageDaysWithoutUnfinishedToday', () {
    final today = DateTime(2026, 12, 17);
    final yesterday = DateTime(2026, 12, 16);

    test('leaves out an unfinished today', () {
      final days = [_day(yesterday, 1.0), _day(today, 0.2)];
      final kept = averageDaysWithoutUnfinishedToday(days, today);
      expect(kept.map((d) => d.date), [yesterday]);
    });

    test('keeps today once it is done like a streak day', () {
      final days = [_day(yesterday, 1.0), _day(today, 0.9)];
      expect(averageDaysWithoutUnfinishedToday(days, today), hasLength(2));
    });

    test('keeps today when it is the only day', () {
      final days = [_day(today, 0.2)];
      expect(averageDaysWithoutUnfinishedToday(days, today), hasLength(1));
    });
  });

  test('a day view refreshes when an app setting changes', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.seedInitialData();
    final repository = DayDetailRepository(database);

    var emits = 0;
    final sub = repository
        .watchDay(DateTime(2026, 12, 18))
        .listen((_) => emits++);
    await pumpEventQueue(times: 50);
    final before = emits;

    await database
        .into(database.appSettings)
        .insert(
          AppSettingsCompanion.insert(key: 'profile.gender', value: 'male'),
        );
    await pumpEventQueue(times: 50);

    expect(emits, greaterThan(before));
    await sub.cancel();
  });
}
