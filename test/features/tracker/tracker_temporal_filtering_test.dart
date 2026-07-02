import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late TrackerRepository repository;

  const categoryId = 'test_category_id';

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    repository = buildTestTrackerRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
    );

    // Insert a dummy category to satisfy foreign key constraints
    await database.into(database.trackerCategories).insert(
          TrackerCategoriesCompanion.insert(
            id: categoryId,
            section: TrackerSection.dhikr.value,
            name: 'Test Category',
            iconKey: 'dhikr',
            colorToken: 'dhikr',
            sortOrder: 1,
          ),
        );
  });

  tearDown(() async {
    await database.close();
  });

  group('Tracker temporal/date-specific filtering tests', () {
    test('1. forDate == null query excludes deleted and legacy archived items', () async {
      // A: Active item
      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: 'item_a',
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Active Dhikr',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              isArchived: const Value(false),
              deletedAt: const Value(null),
            ),
          );

      // B: Soft-deleted item
      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: 'item_b',
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Deleted Dhikr',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 2,
              isArchived: const Value(true),
              deletedAt: Value(DateTime.now().toUtc()),
            ),
          );

      // C: Legacy archived item (isArchived = true, deletedAt = null)
      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: 'item_c',
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Legacy Archived Dhikr',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 3,
              isArchived: const Value(true),
              deletedAt: const Value(null),
            ),
          );

      final activeItems = await repository.watchItems(TrackerSection.dhikr, forDate: null).first;
      expect(activeItems.map((i) => i.id), contains('item_a'));
      expect(activeItems.map((i) => i.id), isNot(contains('item_b')));
      expect(activeItems.map((i) => i.id), isNot(contains('item_c')));
    });

    test('2. When an item is deleted today, it is excluded from today\'s query', () async {
      final today = DateTime(2026, 7, 2); // July 2, 2026 local time

      // Item deleted today (deleted at July 2, 15:00 local time -> July 2, 09:00 UTC)
      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: 'deleted_today',
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Deleted Today',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              createdAt: Value(DateTime.utc(2026, 7, 2, 8, 0, 0)),
              deletedAt: Value(DateTime.utc(2026, 7, 2, 9, 0, 0)),
            ),
          );

      final items = await repository.watchItems(TrackerSection.dhikr, forDate: today).first;
      expect(items.map((i) => i.id), isNot(contains('deleted_today')));
    });

    test('3. When an item is deleted today, it is included in yesterday\'s query', () async {
      final yesterday = DateTime(2026, 7, 1);

      // Item created yesterday, deleted today
      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: 'deleted_today_show_yesterday',
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Deleted Today Show Yesterday',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              createdAt: Value(DateTime.utc(2026, 7, 1, 10, 0, 0)),
              deletedAt: Value(DateTime.utc(2026, 7, 2, 15, 0, 0)),
            ),
          );

      final items = await repository.watchItems(TrackerSection.dhikr, forDate: yesterday).first;
      expect(items.map((i) => i.id), contains('deleted_today_show_yesterday'));
    });

    test('4. Items created after the selected date are excluded', () async {
      final selectedDate = DateTime(2026, 7, 1);

      // Item created tomorrow
      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: 'created_tomorrow',
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Created Tomorrow',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              createdAt: Value(DateTime.utc(2026, 7, 2, 10, 0, 0)),
            ),
          );

      final items = await repository.watchItems(TrackerSection.dhikr, forDate: selectedDate).first;
      expect(items.map((i) => i.id), isNot(contains('created_tomorrow')));
    });

    test('5. Items not deleted are included on all applicable dates', () async {
      final date1 = DateTime(2026, 7, 1);
      final date2 = DateTime(2026, 7, 2);

      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: 'always_active',
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Always Active',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              createdAt: Value(DateTime.utc(2026, 6, 30, 10, 0, 0)),
            ),
          );

      final items1 = await repository.watchItems(TrackerSection.dhikr, forDate: date1).first;
      final items2 = await repository.watchItems(TrackerSection.dhikr, forDate: date2).first;

      expect(items1.map((i) => i.id), contains('always_active'));
      expect(items2.map((i) => i.id), contains('always_active'));
    });

    test('6. Midnight boundary is correct', () async {
      final targetDate = DateTime(2026, 7, 2);
      final nextDayStartLocal = DateTime(2026, 7, 3);
      final nextDayStartUtc = nextDayStartLocal.toUtc();

      // Item deleted exactly at next day midnight start local time (which converts to nextDayStartUtc)
      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: 'boundary_item',
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Boundary Item',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              createdAt: Value(DateTime.utc(2026, 7, 2, 10, 0, 0)),
              deletedAt: Value(nextDayStartUtc),
            ),
          );

      // For targetDate (July 2), B is deleted at nextDayStart, so it should still show on July 2 (using isBiggerOrEqualValue)
      final itemsOnTarget = await repository.watchItems(TrackerSection.dhikr, forDate: targetDate).first;
      expect(itemsOnTarget.map((i) => i.id), contains('boundary_item'));

      // For next day (July 3), boundary_item is deleted, so it should not show
      final itemsOnNextDay = await repository.watchItems(TrackerSection.dhikr, forDate: nextDayStartLocal).first;
      expect(itemsOnNextDay.map((i) => i.id), isNot(contains('boundary_item')));
    });

    test('7. Deleted item\'s historical log is preserved', () async {
      final logDate = DateTime(2026, 7, 1);
      final itemId = 'historical_item';

      // Insert item
      await database.into(database.trackerItems).insert(
            TrackerItemsCompanion.insert(
              id: itemId,
              section: TrackerSection.dhikr.value,
              categoryId: categoryId,
              title: 'Historical Dhikr',
              trackerType: TrackerType.counter.value,
              iconKey: 'dhikr',
              colorToken: 'dhikr',
              sortOrder: 1,
              createdAt: Value(DateTime.utc(2026, 6, 30)),
            ),
          );

      // Log counts on July 1
      await repository.setDhikrCount(
        trackerItemId: itemId,
        date: logDate,
        completedCount: 50,
        targetCount: 100,
      );

      // Now soft-delete it today (July 2)
      await repository.archiveTrackerItem(itemId);

      // Fetch items and logs for July 1 (yesterday)
      final itemsOnYesterday = await repository.watchItems(TrackerSection.dhikr, forDate: logDate).first;
      final logsOnYesterday = await repository.watchDhikrLogsForDate(logDate).first;

      // Expect item is still listed and its log counts are exactly preserved
      expect(itemsOnYesterday.map((i) => i.id), contains(itemId));
      expect(logsOnYesterday.any((l) => l.trackerItemId == itemId && l.completedCount == 50), isTrue);
    });
  });
}
