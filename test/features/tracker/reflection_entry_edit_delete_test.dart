import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_date_utils.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/day_detail/day_detail_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Muhasabah entries can be changed and deleted (Play review, 2026-11: old
/// test entries could not be removed), and only what was written counts.
void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  late TrackerRepository unrestricted;
  late String itemId;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(
      database: database,
      nowProvider: () => DateTime(2026, 6, 27, 18),
      enforceHistoricalEditWindow: true,
    );
    unrestricted = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
    final category = (await unrestricted.getCategories(
      TrackerSection.gunah,
    )).first;
    itemId = await unrestricted.createTrackerItem(
      section: TrackerSection.gunah,
      categoryId: category.id,
      title: 'Daily Reflection',
      trackerType: TrackerType.reflection,
      iconKey: 'lock',
      colorToken: 'reflection',
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<GunahLog> onlyLog() async =>
      (await database.select(database.gunahLogs).get()).single;

  test('an entry older than the edit window can still be deleted', () async {
    await unrestricted.addSelfCorrection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 1),
      mistakeText: 'Test entry',
    );
    await unrestricted.saveDailyReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 2),
      mood: 'peaceful',
      shortNote: 'test',
      tomorrowIntention: '',
    );
    final rows = await database.select(database.gunahLogs).get();

    for (final row in rows) {
      await repository.deleteReflectionLog(row.id);
    }

    expect(await repository.watchSelfCorrectionHistory().first, isEmpty);
    expect(await repository.watchDailyReflectionHistory().first, isEmpty);
    final after = await database.select(database.gunahLogs).get();
    expect(after.every((row) => row.deletedAt != null), isTrue);
  });

  test('a self-correction is changed in place, blanks clear', () async {
    await repository.addSelfCorrection(
      trackerItemId: itemId,
      date: DateTime(2026, 6, 26),
      mistakeText: 'Spoke harshly',
      correctionActionText: 'Istighfar',
    );
    final before = await onlyLog();

    await repository.updateSelfCorrection(
      logId: before.id,
      mistakeText: 'Spoke harshly to my brother',
      correctionStatus: 'done',
      mistakeType: 'anger',
      correctionActionText: '',
      preventionPlan: 'Wait before answering',
    );

    final after = await onlyLog();
    expect(after.id, before.id);
    expect(after.version, before.version + 1);
    expect(after.mistakeText, 'Spoke harshly to my brother');
    expect(after.mistakeType, 'anger');
    expect(after.correctionActionText, isNull);
    expect(after.correctionStatus, 'done');
    expect(after.correctionCompletedAt, isNotNull);
    expect(after.preventionPlan, 'Wait before answering');
  });

  test('a self-correction older than the edit window is not changed', () async {
    await unrestricted.addSelfCorrection(
      trackerItemId: itemId,
      date: DateTime(2026, 6, 20),
      mistakeText: 'Too old',
    );
    final before = await onlyLog();

    await expectLater(
      repository.updateSelfCorrection(
        logId: before.id,
        mistakeText: 'Changed',
        correctionStatus: 'done',
      ),
      throwsArgumentError,
    );
    expect((await onlyLog()).mistakeText, 'Too old');
  });

  test(
    'the day shows what was written; a self-correction is not scored',
    () async {
      final today = AppDateUtils.dateOnly(DateTime.now());
      final category = (await unrestricted.getCategories(
        TrackerSection.gunah,
      )).first;
      // An old per-mistake item with nothing written today.
      await unrestricted.createTrackerItem(
        section: TrackerSection.gunah,
        categoryId: category.id,
        title: 'Backbiting',
        trackerType: TrackerType.reflection,
        iconKey: 'lock',
        colorToken: 'reflection',
      );
      await unrestricted.saveDailyReflection(
        trackerItemId: itemId,
        date: today,
        mood: 'peaceful',
        shortNote: '',
        tomorrowIntention: '',
      );
      await unrestricted.addSelfCorrection(
        trackerItemId: itemId,
        date: today,
        mistakeText: 'Spoke harshly',
      );

      final report = await DayDetailRepository(database).loadDay(today);

      expect(report.reflections, hasLength(2));
      expect(
        report.reflections.map((record) => record.reflectionType).toSet(),
        {'daily_reflection', 'self_correction'},
      );
      expect(report.reflections.scored, hasLength(1));
      expect(report.reflections.scored.single.isPositive, isTrue);
    },
  );
}
