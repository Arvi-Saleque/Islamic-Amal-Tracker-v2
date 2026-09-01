import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'daily amal date stream excludes tombstones but preserves them',
    () async {
      final now = DateTime.now();
      final date = DateTime(now.year, now.month, now.day);
      final categoryId = await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Daily Amal',
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final activeItemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Active amal',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final deletedItemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Deleted amal',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await repository.setDailyAmalCompletion(
        trackerItemId: activeItemId,
        date: date,
        isCompleted: true,
      );
      await repository.setDailyAmalCompletion(
        trackerItemId: deletedItemId,
        date: date,
        isCompleted: true,
      );
      await (database.update(
        database.dailyAmalLogs,
      )..where((log) => log.trackerItemId.equals(deletedItemId))).write(
        DailyAmalLogsCompanion(deletedAt: Value(DateTime.now().toUtc())),
      );

      final visibleLogs = await repository
          .watchDailyAmalLogsForDate(date)
          .first;
      final storedLogs = await database.select(database.dailyAmalLogs).get();

      expect(visibleLogs.map((log) => log.trackerItemId), [activeItemId]);
      expect(storedLogs, hasLength(2));
      expect(
        storedLogs
            .singleWhere((log) => log.trackerItemId == deletedItemId)
            .deletedAt,
        isNotNull,
      );
    },
  );

  test('dhikr date stream excludes tombstones but preserves them', () async {
    final now = DateTime.now();
    final date = DateTime(now.year, now.month, now.day);
    final categoryId = await repository.createCategory(
      section: TrackerSection.dhikr,
      name: 'Dhikr',
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
    final activeItemId = await repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: categoryId,
      title: 'Active dhikr',
      trackerType: TrackerType.counter,
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
    final deletedItemId = await repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: categoryId,
      title: 'Deleted dhikr',
      trackerType: TrackerType.counter,
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );

    await repository.setDhikrCount(
      trackerItemId: activeItemId,
      date: date,
      completedCount: 33,
      targetCount: 33,
    );
    await repository.setDhikrCount(
      trackerItemId: deletedItemId,
      date: date,
      completedCount: 33,
      targetCount: 33,
    );
    await (database.update(database.dhikrLogs)
          ..where((log) => log.trackerItemId.equals(deletedItemId)))
        .write(DhikrLogsCompanion(deletedAt: Value(DateTime.now().toUtc())));

    final visibleLogs = await repository.watchDhikrLogsForDate(date).first;
    final storedLogs = await database.select(database.dhikrLogs).get();

    expect(visibleLogs.map((log) => log.trackerItemId), [activeItemId]);
    expect(storedLogs, hasLength(2));
    expect(
      storedLogs
          .singleWhere((log) => log.trackerItemId == deletedItemId)
          .deletedAt,
      isNotNull,
    );
  });
}
