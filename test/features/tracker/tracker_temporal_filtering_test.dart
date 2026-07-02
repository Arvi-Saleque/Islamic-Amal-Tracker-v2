import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  late String categoryId;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);

    // Create a base category for testing
    categoryId = await repository.createCategory(
      section: TrackerSection.dhikr,
      name: 'Test Dhikr',
      iconKey: 'dhikr',
      colorToken: 'dhikr',
    );
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'excludes soft-deleted item from today\'s active list (forDate == null)',
    () async {
      // 1. Create a tracker item
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: categoryId,
        title: 'Item A',
        trackerType: TrackerType.counter,
        iconKey: 'dhikr',
        colorToken: 'dhikr',
      );

      // Verify it is active
      var activeItems = await repository.watchItems(TrackerSection.dhikr).first;
      expect(activeItems.any((item) => item.id == itemId), isTrue);

      // 2. Soft-delete/Archive it
      await repository.archiveTrackerItem(itemId);

      // Verify it is excluded from active list
      activeItems = await repository.watchItems(TrackerSection.dhikr).first;
      expect(activeItems.any((item) => item.id == itemId), isFalse);
    },
  );

  test(
    'includes soft-deleted item in yesterday\'s list (forDate != null)',
    () async {
      // Setup time constants (local timezone & UTC conversions)
      final todayLocal = DateTime(2026, 7, 2);
      final yesterdayLocal = DateTime(2026, 7, 1);

      // 1. Manually insert tracker item created yesterday
      final itemId = 'test-item-yesterday';
      final yesterdayUtc = yesterdayLocal
          .add(const Duration(hours: 12))
          .toUtc(); // Created midday yesterday
      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: itemId,
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Yesterday Active Item',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              createdAt: Value(yesterdayUtc),
              updatedAt: Value(yesterdayUtc),
            ),
          );

      // 2. Soft delete it today
      final todayUtc = todayLocal
          .add(const Duration(hours: 12))
          .toUtc(); // Deleted midday today
      await (database.update(
        database.trackerItems,
      )..where((t) => t.id.equals(itemId))).write(
        TrackerItemsCompanion(
          isArchived: const Value(true),
          deletedAt: Value(todayUtc),
          updatedAt: Value(todayUtc),
        ),
      );

      // 3. Query items for yesterday
      final yesterdayItems = await repository
          .watchItems(TrackerSection.dhikr, forDate: yesterdayLocal)
          .first;
      expect(yesterdayItems.any((item) => item.id == itemId), isTrue);

      // 4. Query items for today (deleted date)
      final todayItems = await repository
          .watchItems(TrackerSection.dhikr, forDate: todayLocal)
          .first;
      expect(todayItems.any((item) => item.id == itemId), isFalse);
    },
  );

  test('excludes items created in the future relative to forDate', () async {
    final todayLocal = DateTime(2026, 7, 2);
    final tomorrowLocal = DateTime(2026, 7, 3);

    // Manually insert an item created tomorrow
    final itemId = 'test-future-item';
    final tomorrowUtc = tomorrowLocal.add(const Duration(hours: 6)).toUtc();
    await database
        .into(database.trackerItems)
        .insert(
          TrackerItemsCompanion.insert(
            id: itemId,
            section: TrackerSection.dhikr.value,
            categoryId: categoryId,
            title: 'Future Item',
            trackerType: TrackerType.counter.value,
            iconKey: 'dhikr',
            colorToken: 'dhikr',
            sortOrder: 1,
            createdAt: Value(tomorrowUtc),
            updatedAt: Value(tomorrowUtc),
          ),
        );

    // Query for today (should not see future item)
    final todayItems = await repository
        .watchItems(TrackerSection.dhikr, forDate: todayLocal)
        .first;
    expect(todayItems.any((item) => item.id == itemId), isFalse);

    // Query for tomorrow (should see it)
    final tomorrowItems = await repository
        .watchItems(TrackerSection.dhikr, forDate: tomorrowLocal)
        .first;
    expect(tomorrowItems.any((item) => item.id == itemId), isTrue);
  });

  test(
    'active query (forDate == null) excludes legacy archived items (isArchived == true)',
    () async {
      final itemId = 'legacy-archived-item';
      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: itemId,
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Legacy Archived',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              isArchived: const Value(
                true,
              ), // Archived, but deletedAt might be null in legacy rows
            ),
          );

      // Active query should exclude it
      final activeItems = await repository
          .watchItems(TrackerSection.dhikr)
          .first;
      expect(activeItems.any((item) => item.id == itemId), isFalse);
    },
  );

  test('exact midnight boundary check', () async {
    final yesterdayLocal = DateTime(2026, 7, 1);
    final nextDayStartUtc = DateTime(
      2026,
      7,
      2,
    ).toUtc(); // July 2, 00:00:00 UTC (Next day start)

    final itemId = 'midnight-deleted-item';
    await database
        .into(database.trackerItems)
        .insert(
          TrackerItemsCompanion.insert(
            id: itemId,
            section: TrackerSection.dhikr.value,
            categoryId: categoryId,
            title: 'Deleted Exactly At Midnight',
            trackerType: TrackerType.counter.value,
            iconKey: 'dhikr',
            colorToken: 'dhikr',
            sortOrder: 1,
            createdAt: Value(yesterdayLocal.toUtc()),
            deletedAt: Value(
              nextDayStartUtc,
            ), // Deleted exactly at the start of next day
            isArchived: const Value(true),
          ),
        );

    // Query for yesterday should still include it
    final yesterdayItems = await repository
        .watchItems(TrackerSection.dhikr, forDate: yesterdayLocal)
        .first;
    expect(yesterdayItems.any((item) => item.id == itemId), isTrue);
  });

  test('deleted item logs remain queryable', () async {
    final date = DateTime(2026, 7, 1);
    final itemId = 'log-preservation-item';

    // 1. Insert item and its log
    await database
        .into(database.trackerItems)
        .insert(
          TrackerItemsCompanion.insert(
            id: itemId,
            section: TrackerSection.dhikr.value,
            categoryId: categoryId,
            title: 'Completed Item',
            trackerType: TrackerType.counter.value,
            iconKey: 'dhikr',
            colorToken: 'dhikr',
            sortOrder: 1,
          ),
        );

    await repository.setDhikrCount(
      trackerItemId: itemId,
      date: date,
      completedCount: 100,
      targetCount: 100,
    );

    // 2. Soft-delete the item today
    await repository.archiveTrackerItem(itemId);

    // 3. Verify that logs for that date still exist and return the count
    final logs = await repository.watchDhikrLogsForDate(date).first;
    final log = logs.singleWhere((l) => l.trackerItemId == itemId);
    expect(log.completedCount, 100);
  });
}
