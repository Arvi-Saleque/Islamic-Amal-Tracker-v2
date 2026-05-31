import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late TrackerRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    repository = buildTestTrackerRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> clearOutbox() => database.delete(database.syncOutbox).go();

  Future<String> createReadingItem({
    String title = 'Read Quran',
    double? targetValue = 5,
  }) async {
    final category = (await repository.getCategories(
      TrackerSection.reading,
    )).first;

    return repository.createTrackerItem(
      section: TrackerSection.reading,
      categoryId: category.id,
      title: title,
      trackerType: TrackerType.readingProgress,
      targetValue: targetValue,
      unit: ReadingUnit.pages.value,
      iconKey: 'menu_book',
      colorToken: 'dua',
    );
  }

  test('creates reading item and enqueues reading_items upsert', () async {
    final itemId = await createReadingItem();

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((row) => row.id == itemId);
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(item.section, TrackerSection.reading.value);
    expect(item.syncStatus, SyncRecordStatuses.pending);
    expect(item.sourceDeviceId, isNotNull);
    expect(operation.recordTableName, SyncTableNames.readingItems);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.recordRemoteId, item.remoteId);
    expect(operation.baseVersion, 0);
    expect(payload['title'], 'Read Quran');
    expect(payload['version'], 1);
  });

  test(
    'updates and reorders reading item with reading_items upserts',
    () async {
      final itemId = await createReadingItem(title: 'Old title');
      final category = (await repository.getCategories(
        TrackerSection.reading,
      )).first;
      await clearOutbox();

      await repository.updateTrackerItem(
        trackerItemId: itemId,
        categoryId: category.id,
        title: 'New title',
        targetValue: 7,
        unit: ReadingUnit.pages.value,
        iconKey: 'menu_book',
        colorToken: 'dua',
      );
      await repository.updateTrackerItemSortOrder(
        trackerItemId: itemId,
        sortOrder: 4,
      );

      final item = (await database.select(database.trackerItems).get())
          .singleWhere((row) => row.id == itemId);
      final operations = await outboxDao.getPendingOperations();
      final updatePayload =
          jsonDecode(operations.first.payloadJson) as Map<String, dynamic>;
      final reorderPayload =
          jsonDecode(operations.last.payloadJson) as Map<String, dynamic>;

      expect(item.title, 'New title');
      expect(item.sortOrder, 4);
      expect(item.version, 3);
      expect(operations.map((operation) => operation.recordTableName), [
        SyncTableNames.readingItems,
        SyncTableNames.readingItems,
      ]);
      expect(operations.map((operation) => operation.baseVersion), [1, 2]);
      expect(updatePayload['title'], 'New title');
      expect(updatePayload['version'], 2);
      expect(reorderPayload['sort_order'], 4);
      expect(reorderPayload['version'], 3);
    },
  );

  test('deletes reading item with soft delete and delete outbox', () async {
    final itemId = await createReadingItem(title: 'Temporary reading');
    await clearOutbox();

    await repository.archiveTrackerItem(itemId);

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((row) => row.id == itemId);
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(item.isArchived, isTrue);
    expect(item.deletedAt, isNotNull);
    expect(item.syncStatus, SyncRecordStatuses.pending);
    expect(item.version, 2);
    expect(operation.recordTableName, SyncTableNames.readingItems);
    expect(operation.operationType, SyncOperationTypes.delete);
    expect(operation.baseVersion, 1);
    expect(payload['deleted_at'], isNotNull);
    expect(payload['version'], 2);
  });

  test('sets reading progress and enqueues reading_logs upsert', () async {
    final itemId = await createReadingItem();
    await clearOutbox();

    await repository.setReadingProgress(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      readingType: ReadingType.quran,
      completedValue: 5,
      targetValue: 5,
      unit: ReadingUnit.pages,
      sourceName: 'Quran',
    );

    final log = (await database.select(database.readingLogs).get()).single;
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(log.syncStatus, SyncRecordStatuses.pending);
    expect(log.sourceDeviceId, isNotNull);
    expect(log.version, 1);
    expect(log.remoteId, isNotEmpty);
    expect(log.completedAt, isNotNull);
    expect(operation.recordTableName, SyncTableNames.readingLogs);
    expect(operation.recordRemoteId, log.remoteId);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.baseVersion, 0);
    expect(payload['remote_id'], log.remoteId);
    expect(payload['completed_value'], 5);
    expect(payload['version'], 1);
  });

  test(
    'updates reading progress with stable remoteId and previous baseVersion',
    () async {
      final itemId = await createReadingItem();
      await clearOutbox();

      await repository.setReadingProgress(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        readingType: ReadingType.quran,
        completedValue: 2,
        targetValue: 5,
        unit: ReadingUnit.pages,
      );
      final initialLog =
          (await database.select(database.readingLogs).get()).single;

      await repository.setReadingProgress(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        readingType: ReadingType.quran,
        completedValue: 5,
        targetValue: 5,
        unit: ReadingUnit.pages,
      );

      final updatedLog =
          (await database.select(database.readingLogs).get()).single;
      final operations = await outboxDao.getPendingOperations();
      final updatePayload =
          jsonDecode(operations.last.payloadJson) as Map<String, dynamic>;

      expect(updatedLog.remoteId, initialLog.remoteId);
      expect(updatedLog.version, 2);
      expect(updatedLog.completedAt, isNotNull);
      expect(operations.last.recordTableName, SyncTableNames.readingLogs);
      expect(operations.last.recordRemoteId, initialLog.remoteId);
      expect(operations.last.baseVersion, 1);
      expect(updatePayload['remote_id'], initialLog.remoteId);
      expect(updatePayload['completed_value'], 5);
      expect(updatePayload['version'], 2);
    },
  );

  test('rolls back reading progress when outbox enqueue throws', () async {
    final itemId = await createReadingItem();
    await clearOutbox();
    final failingRepository = buildTestTrackerRepository(
      database: database,
      outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
    );

    await expectLater(
      failingRepository.setReadingProgress(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        readingType: ReadingType.quran,
        completedValue: 5,
        targetValue: 5,
        unit: ReadingUnit.pages,
      ),
      throwsStateError,
    );

    expect(await database.select(database.readingLogs).get(), isEmpty);
    expect(await database.select(database.trackerActionEvents).get(), isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });
}

class _ThrowingSyncOutboxWriter extends SyncOutboxWriter {
  const _ThrowingSyncOutboxWriter(super.outboxDao);

  @override
  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) async {
    throw StateError('forced outbox failure');
  }
}
