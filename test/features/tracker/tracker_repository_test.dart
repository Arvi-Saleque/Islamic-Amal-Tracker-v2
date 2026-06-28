import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';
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

  test('creates custom categories and tracker items', () async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Study',
      iconKey: 'school',
      colorToken: 'amal',
    );

    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Read Islamic notes',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    final items = await database.select(database.trackerItems).get();
    final item = items.singleWhere((item) => item.id == itemId);

    expect(item.title, 'Read Islamic notes');
    expect(item.syncStatus, SyncRecordStatuses.pending);
    expect(item.isArchived, isFalse);
  });

  test(
    'creates category and enqueues mapped upsert with base version zero',
    () async {
      final categoryId = await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Study',
        iconKey: 'school',
        colorToken: 'amal',
      );

      final category = (await database.select(database.trackerCategories).get())
          .singleWhere((row) => row.id == categoryId);
      final operations = await outboxDao.getPendingOperations();
      final operation = operations.single;
      final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

      expect(category.version, 1);
      expect(category.sourceDeviceId, isNotNull);
      expect(operation.recordTableName, SyncTableNames.trackerCategories);
      expect(operation.recordRemoteId, category.remoteId);
      expect(operation.operationType, SyncOperationTypes.upsert);
      expect(operation.baseVersion, 0);
      expect(payload['name'], 'Study');
      expect(payload['version'], 1);
    },
  );

  test(
    'updates category and enqueues upsert with previous base version',
    () async {
      final categoryId = await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Old name',
        iconKey: 'school',
        colorToken: 'amal',
      );

      await repository.updateCategory(
        categoryId: categoryId,
        name: 'New name',
        iconKey: 'menu_book',
        colorToken: 'dua',
      );

      final category = (await database.select(database.trackerCategories).get())
          .singleWhere((row) => row.id == categoryId);
      final operations = await outboxDao.getPendingOperations();
      final operation = operations.last;
      final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

      expect(category.version, 2);
      expect(operation.recordTableName, SyncTableNames.trackerCategories);
      expect(operation.operationType, SyncOperationTypes.upsert);
      expect(operation.baseVersion, 1);
      expect(payload['name'], 'New name');
      expect(payload['version'], 2);
    },
  );

  test(
    'archives category and enqueues delete for it and its child item',
    () async {
      final categoryId = await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Temporary',
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Temporary amal',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await repository.archiveCategory(categoryId);

      final category = (await database.select(database.trackerCategories).get())
          .singleWhere((row) => row.id == categoryId);
      final item = (await database.select(database.trackerItems).get())
          .singleWhere((row) => row.id == itemId);
      final operations = await outboxDao.getPendingOperations();
      final deleteOperations = operations
          .where(
            (operation) => operation.operationType == SyncOperationTypes.delete,
          )
          .toList();

      expect(category.deletedAt, isNotNull);
      expect(category.version, 2);
      expect(item.deletedAt, isNotNull);
      expect(item.version, 2);
      expect(deleteOperations, hasLength(2));
      expect(
        deleteOperations.map((operation) => operation.recordTableName),
        containsAll([
          SyncTableNames.trackerCategories,
          SyncTableNames.trackerItems,
        ]),
      );
      expect(
        deleteOperations.every((operation) => operation.baseVersion == 1),
        isTrue,
      );
    },
  );

  test('rolls back category creation when outbox enqueue throws', () async {
    final failingRepository = buildTestTrackerRepository(
      database: database,
      outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
    );

    await expectLater(
      failingRepository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Never persisted',
        iconKey: 'school',
        colorToken: 'amal',
      ),
      throwsStateError,
    );

    final categories = await database.select(database.trackerCategories).get();
    expect(
      categories.any((category) => category.name == 'Never persisted'),
      isFalse,
    );
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('creates tracker item and enqueues mapped upsert', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;

    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Read notes',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((row) => row.id == itemId);
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(item.version, 1);
    expect(item.sourceDeviceId, isNotNull);
    expect(operation.recordTableName, SyncTableNames.trackerItems);
    expect(operation.recordRemoteId, item.remoteId);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.baseVersion, 0);
    expect(payload['title'], 'Read notes');
    expect(payload['version'], 1);
  });

  test(
    'updates and reorders tracker item with previous base versions',
    () async {
      final category = (await repository.getCategories(
        TrackerSection.dailyAmal,
      )).first;
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Old title',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await repository.updateTrackerItem(
        trackerItemId: itemId,
        categoryId: category.id,
        title: 'New title',
        iconKey: 'menu_book',
        colorToken: 'dua',
      );
      await repository.updateTrackerItemSortOrder(
        trackerItemId: itemId,
        sortOrder: 7,
      );

      final item = (await database.select(database.trackerItems).get())
          .singleWhere((row) => row.id == itemId);
      final operations = await outboxDao.getPendingOperations();
      final updatePayload =
          jsonDecode(operations[1].payloadJson) as Map<String, dynamic>;
      final reorderPayload =
          jsonDecode(operations[2].payloadJson) as Map<String, dynamic>;

      expect(item.title, 'New title');
      expect(item.sortOrder, 7);
      expect(item.version, 3);
      expect(operations.map((operation) => operation.baseVersion), [0, 1, 2]);
      expect(updatePayload['title'], 'New title');
      expect(updatePayload['version'], 2);
      expect(reorderPayload['sort_order'], 7);
      expect(reorderPayload['version'], 3);
    },
  );

  test(
    'archives tracker item with soft delete and delete outbox operation',
    () async {
      final category = (await repository.getCategories(
        TrackerSection.dailyAmal,
      )).first;
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Temporary item',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await repository.archiveTrackerItem(itemId);

      final item = (await database.select(database.trackerItems).get())
          .singleWhere((row) => row.id == itemId);
      final operations = await outboxDao.getPendingOperations();
      final deleteOperation = operations.last;

      expect(item.isArchived, isTrue);
      expect(item.deletedAt, isNotNull);
      expect(item.syncStatus, SyncRecordStatuses.pending);
      expect(item.version, 2);
      expect(deleteOperation.recordTableName, SyncTableNames.trackerItems);
      expect(deleteOperation.operationType, SyncOperationTypes.delete);
      expect(deleteOperation.baseVersion, 1);
    },
  );

  test('rolls back tracker item creation when outbox enqueue throws', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final failingRepository = buildTestTrackerRepository(
      database: database,
      outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
    );

    await expectLater(
      failingRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Never persisted',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      ),
      throwsStateError,
    );

    final items = await database.select(database.trackerItems).get();
    expect(items.any((item) => item.title == 'Never persisted'), isFalse);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('active tracker item queries exclude soft-deleted rows', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Soft deleted',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await (database.update(
      database.trackerItems,
    )..where((item) => item.id.equals(itemId))).write(
      TrackerItemsCompanion(
        isArchived: const Value(false),
        deletedAt: Value(DateTime.now().toUtc()),
      ),
    );

    final activeItems = await repository.getItems(TrackerSection.dailyAmal);

    expect(activeItems.map((item) => item.id), isNot(contains(itemId)));
  });

  test('marks daily amal completion and enqueues mapped upsert', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Read Surah Mulk',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    await clearOutbox();

    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      isCompleted: true,
    );

    final logs = await database.select(database.dailyAmalLogs).get();
    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == itemId);
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(logs, hasLength(1));
    expect(logs.single.isCompleted, isTrue);
    expect(logs.single.syncStatus, SyncRecordStatuses.pending);
    expect(logs.single.version, 1);
    expect(logs.single.sourceDeviceId, isNotNull);
    expect(logs.single.remoteId, isNotEmpty);
    expect(operation.recordTableName, SyncTableNames.dailyAmalLogs);
    expect(operation.recordRemoteId, logs.single.remoteId);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.baseVersion, 0);
    expect(payload['tracker_item_id'], item.remoteId);
    expect(payload['tracker_item_local_id'], item.id);
    expect(payload['tracker_item_remote_id'], item.remoteId);
    expect(payload['local_date'], '2026-05-16');
    expect(payload['completed_value'], 1);
    expect(payload['is_completed'], isTrue);
    expect(payload['version'], 1);
  });

  test('marks daily amal undone and enqueues upsert', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Undo amal',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      isCompleted: true,
    );
    await clearOutbox();

    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      isCompleted: false,
    );

    final log = (await database.select(database.dailyAmalLogs).get()).single;
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(log.isCompleted, isFalse);
    expect(log.completedValue, 0);
    expect(log.version, 2);
    expect(operation.recordTableName, SyncTableNames.dailyAmalLogs);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.baseVersion, 1);
    expect(payload['is_completed'], isFalse);
    expect(payload['completed_value'], 0);
    expect(payload['version'], 2);
  });

  test('rolls back daily amal creation when outbox enqueue throws', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Rollback amal',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    await clearOutbox();
    final failingRepository = buildTestTrackerRepository(
      database: database,
      outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
    );

    await expectLater(
      failingRepository.setDailyAmalCompletion(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        isCompleted: true,
      ),
      throwsStateError,
    );

    expect(await database.select(database.dailyAmalLogs).get(), isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('records amal completion once and preserves widget source', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Widget amal',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final actionAt = DateTime(2026, 5, 16, 7, 30);

    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      isCompleted: true,
      source: SmartEventSource.widget,
      actionAt: actionAt,
    );
    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      isCompleted: true,
      source: SmartEventSource.widget,
      actionAt: actionAt,
    );

    final events = await database.select(database.trackerActionEvents).get();

    expect(events, hasLength(1));
    expect(events.single.itemType, SmartItemType.amal.value);
    expect(events.single.actionType, SmartActionType.completed.value);
    expect(events.single.actionAt, actionAt);
    expect(events.single.source, SmartEventSource.widget.value);
  });

  test('sets daily amal partial progress with snapshots', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Study hadith',
      trackerType: TrackerType.counter,
      targetValue: 5,
      unit: 'pages',
      iconKey: 'menu_book',
      colorToken: 'amal',
    );

    await repository.setDailyAmalProgress(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      completedValue: 3,
      note: 'After Fajr',
    );

    var logs = await database.select(database.dailyAmalLogs).get();

    expect(logs.single.completedValue, 3);
    expect(logs.single.targetValueSnapshot, 5);
    expect(logs.single.snapshotTargetValue, 5);
    expect(logs.single.unitSnapshot, 'pages');
    expect(logs.single.snapshotUnit, 'pages');
    expect(logs.single.isCompleted, isFalse);
    expect(logs.single.completedAt, isNull);
    expect(logs.single.note, 'After Fajr');
    expect(logs.single.syncStatus, SyncRecordStatuses.pending);

    await repository.setDailyAmalProgress(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      completedValue: 5,
    );

    logs = await database.select(database.dailyAmalLogs).get();

    expect(logs.single.completedValue, 5);
    expect(logs.single.isCompleted, isTrue);
    expect(logs.single.completedAt, isNotNull);
    expect(logs.single.note, 'After Fajr');
    expect(logs.single.syncStatus, SyncRecordStatuses.pending);
  });

  test('adds a dua to Daily Amal with source metadata', () async {
    final dua = (await database.select(database.duaEntries).get()).first;

    final result = await repository.addDuaToRoutine(dua, null);

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == result.trackerItemId);
    final category = (await database.select(database.trackerCategories).get())
        .singleWhere((category) => category.id == item.categoryId);
    final metadata = Map<String, Object?>.from(
      jsonDecode(item.metadataJson!) as Map,
    );

    expect(result.wasCreated, isTrue);
    expect(item.section, TrackerSection.dailyAmal.value);
    expect(item.title, dua.title);
    expect(item.description, dua.englishMeaning);
    expect(item.trackerType, TrackerType.boolean.value);
    expect(item.iconKey, 'menu_book');
    expect(category.name, 'Dua');
    expect(metadata['source'], 'dua');
    expect(metadata['duaId'], dua.id);
    expect(metadata['sourceReference'], dua.sourceReference);
  });

  test('does not duplicate a dua already added to Daily Amal', () async {
    final dua = (await database.select(database.duaEntries).get()).first;

    final firstResult = await repository.addDuaToRoutine(dua, null);
    final secondResult = await repository.addDuaToRoutine(dua, null);

    final items = await repository.getItems(TrackerSection.dailyAmal);
    final linkedItems = items.where((item) {
      final metadata = Map<String, Object?>.from(
        jsonDecode(item.metadataJson ?? '{}') as Map,
      );
      return metadata['source'] == 'dua' && metadata['duaId'] == dua.id;
    }).toList();

    expect(firstResult.wasCreated, isTrue);
    expect(secondResult.wasCreated, isFalse);
    expect(secondResult.trackerItemId, firstResult.trackerItemId);
    expect(linkedItems, hasLength(1));
  });

  test('adds dhikr count and keeps target metadata', () async {
    final category = (await repository.getCategories(
      TrackerSection.dhikr,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: 'SubhanAllah',
      trackerType: TrackerType.counter,
      targetValue: 33,
      unit: 'count',
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );

    await repository.addDhikrCount(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      amount: 1,
      targetCount: 33,
    );
    await repository.addDhikrCount(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      amount: 10,
      targetCount: 33,
    );

    final logs = await database.select(database.dhikrLogs).get();

    expect(logs, hasLength(1));
    expect(logs.single.completedCount, 11);
    expect(logs.single.sessionCount, 2);
    expect(logs.single.targetCount, 33);
    expect(logs.single.syncStatus, SyncRecordStatuses.pending);
  });

  test('sets dhikr count and clamps negative values', () async {
    final category = (await repository.getCategories(
      TrackerSection.dhikr,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: 'Alhamdulillah',
      trackerType: TrackerType.counter,
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );

    await repository.setDhikrCount(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      completedCount: -5,
      targetCount: 100,
    );

    final logs = await database.select(database.dhikrLogs).get();

    expect(logs.single.completedCount, 0);
    expect(logs.single.targetCount, 100);
  });

  test('records dhikr count changes, target completion, and reset', () async {
    final category = (await repository.getCategories(
      TrackerSection.dhikr,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: 'Tasbih',
      trackerType: TrackerType.counter,
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );

    await repository.addDhikrCount(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      amount: 2,
      targetCount: 3,
    );
    await repository.addDhikrCount(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      amount: 1,
      targetCount: 3,
    );
    await repository.setDhikrCount(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      completedCount: 0,
      targetCount: 3,
    );

    final events = await database.select(database.trackerActionEvents).get();

    expect(events.map((event) => event.actionType), [
      SmartActionType.incremented.value,
      SmartActionType.incremented.value,
      SmartActionType.completed.value,
      SmartActionType.reset.value,
    ]);
    expect(events.last.valueDelta, -3);
  });

  test('sets reading progress and clamps negative completed value', () async {
    final category = (await repository.getCategories(
      TrackerSection.reading,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.reading,
      categoryId: category.id,
      title: 'Read Quran',
      trackerType: TrackerType.readingProgress,
      targetValue: 5,
      unit: ReadingUnit.pages.value,
      iconKey: 'menu_book',
      colorToken: 'dua',
    );

    await repository.setReadingProgress(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      readingType: ReadingType.quran,
      completedValue: -3,
      targetValue: 5,
      unit: ReadingUnit.pages,
      sourceName: 'Quran',
      startReference: 'Al-Fatihah',
      endReference: 'Al-Baqarah 5',
      durationMinutes: 12,
      note: '  ',
    );

    final logs = await repository
        .watchReadingLogsForDate(DateTime(2026, 5, 16))
        .first;

    expect(logs.single.completedValue, 0);
    expect(logs.single.targetValue, 5);
    expect(logs.single.unit, ReadingUnit.pages.value);
    expect(logs.single.sourceName, 'Quran');
    expect(logs.single.note, isNull);
    expect(logs.single.syncStatus, SyncRecordStatuses.pending);
  });

  test(
    'uses tracker target snapshot for reading progress completion',
    () async {
      final category = (await repository.getCategories(
        TrackerSection.reading,
      )).first;
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.reading,
        categoryId: category.id,
        title: 'Read tafsir',
        trackerType: TrackerType.readingProgress,
        targetValue: 4,
        unit: ReadingUnit.pages.value,
        iconKey: 'menu_book',
        colorToken: 'dua',
      );

      await repository.setReadingProgress(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        readingType: ReadingType.islamicBook,
        completedValue: 4,
        unit: ReadingUnit.pages,
      );

      final logs = await database.select(database.readingLogs).get();

      expect(logs.single.targetValueSnapshot, 4);
      expect(logs.single.snapshotTargetValue, 4);
      expect(logs.single.completedAt, isNotNull);
    },
  );

  test(
    'records reading progress and target completion without duplicates',
    () async {
      final category = (await repository.getCategories(
        TrackerSection.reading,
      )).first;
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.reading,
        categoryId: category.id,
        title: 'Read Quran',
        trackerType: TrackerType.readingProgress,
        targetValue: 2,
        unit: ReadingUnit.pages.value,
        iconKey: 'menu_book',
        colorToken: 'dua',
      );

      await repository.setReadingProgress(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        readingType: ReadingType.quran,
        completedValue: 2,
        unit: ReadingUnit.pages,
      );
      await repository.setReadingProgress(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        readingType: ReadingType.quran,
        completedValue: 2,
        unit: ReadingUnit.pages,
      );

      final events = await database.select(database.trackerActionEvents).get();

      expect(events.map((event) => event.actionType), [
        SmartActionType.incremented.value,
        SmartActionType.completed.value,
      ]);
      expect(
        events.every((event) => event.itemType == SmartItemType.reading.value),
        isTrue,
      );
    },
  );

  test('sets private reflection status and clamps resistance count', () async {
    final category = (await repository.getCategories(
      TrackerSection.gunah,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.gunah,
      categoryId: category.id,
      title: 'Lower gaze',
      trackerType: TrackerType.reflection,
      iconKey: 'lock',
      colorToken: 'warning',
    );

    await repository.setGunahReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      status: GunahStatus.resisted,
      resistanceCount: -2,
      note: 'Stayed careful.',
    );

    final logs = await repository
        .watchGunahLogsForDate(DateTime(2026, 5, 16))
        .first;

    expect(logs.single.status, GunahStatus.resisted.value);
    expect(logs.single.resistanceCount, 0);
    expect(logs.single.note, 'Stayed careful.');
    expect(logs.single.isPrivate, isTrue);
    expect(logs.single.syncStatus, SyncRecordStatuses.pending);
  });

  test('gets only active tracker items for a section', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final activeItemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Active amal',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final archivedItemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Removed amal',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await repository.archiveTrackerItem(archivedItemId);

    final activeItems = await repository.getItems(TrackerSection.dailyAmal);

    expect(activeItems.map((item) => item.id), contains(activeItemId));
    expect(activeItems.map((item) => item.id), isNot(contains(archivedItemId)));
  });

  test('archives tracker item without deleting existing logs', () async {
    final category = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Call parents',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      isCompleted: true,
    );
    await repository.archiveTrackerItem(itemId);

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == itemId);
    final logs = await database.select(database.dailyAmalLogs).get();

    expect(item.isArchived, isTrue);
    expect(item.deletedAt, isNotNull);
    expect(item.syncStatus, SyncRecordStatuses.pending);
    expect(logs, hasLength(1));
  });

  test(
    'archived tracker item rejects new log mutations without writes',
    () async {
      final category = (await repository.getCategories(
        TrackerSection.dailyAmal,
      )).first;

      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Archived mutation target',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await repository.archiveTrackerItem(itemId);
      await clearOutbox();

      await expectLater(
        repository.setDailyAmalCompletion(
          trackerItemId: itemId,
          date: DateTime(2026, 5, 16),
          isCompleted: true,
        ),
        throwsArgumentError,
      );

      final logs = await database.select(database.dailyAmalLogs).get();
      final operations = await outboxDao.getPendingOperations();

      expect(logs, isEmpty);
      expect(operations, isEmpty);
    },
  );

  test('archived category rejects creating a new child tracker item', () async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Archived parent',
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await repository.archiveCategory(categoryId);
    await clearOutbox();

    await expectLater(
      repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Orphan amal',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      ),
      throwsArgumentError,
    );

    final category = (await database.select(database.trackerCategories).get())
        .singleWhere((row) => row.id == categoryId);

    final childItems = (await database.select(database.trackerItems).get())
        .where((item) => item.categoryId == categoryId);

    expect(category.deletedAt, isNotNull);
    expect(category.isArchived, isTrue);
    expect(childItems, isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('tracker item section must match its parent category section', () async {
    final dhikrCategoryId = await repository.createCategory(
      section: TrackerSection.dhikr,
      name: 'Dhikr parent',
      iconKey: 'counter',
      colorToken: 'dhikr',
    );

    await clearOutbox();

    await expectLater(
      repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: dhikrCategoryId,
        title: 'Wrong section child',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      ),
      throwsArgumentError,
    );

    final childItems = (await database.select(database.trackerItems).get())
        .where((item) => item.categoryId == dhikrCategoryId);

    expect(childItems, isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test(
    'tracker item update rejects moving into an archived category',
    () async {
      final sourceCategory = (await repository.getCategories(
        TrackerSection.dailyAmal,
      )).first;

      final archivedCategoryId = await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Archived update target',
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: sourceCategory.id,
        title: 'Original title',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await repository.archiveCategory(archivedCategoryId);
      await clearOutbox();

      await expectLater(
        repository.updateTrackerItem(
          trackerItemId: itemId,
          categoryId: archivedCategoryId,
          title: 'Moved title',
          iconKey: 'checklist',
          colorToken: 'amal',
        ),
        throwsArgumentError,
      );

      final item = (await database.select(database.trackerItems).get())
          .singleWhere((row) => row.id == itemId);

      expect(item.categoryId, sourceCategory.id);
      expect(item.title, 'Original title');
      expect(await outboxDao.getPendingOperations(), isEmpty);
    },
  );

  test('tracker item update rejects moving into another section', () async {
    final dailyAmalCategory = (await repository.getCategories(
      TrackerSection.dailyAmal,
    )).first;

    final dhikrCategoryId = await repository.createCategory(
      section: TrackerSection.dhikr,
      name: 'Dhikr update target',
      iconKey: 'counter',
      colorToken: 'dhikr',
    );

    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: dailyAmalCategory.id,
      title: 'Daily Amal item',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await clearOutbox();

    await expectLater(
      repository.updateTrackerItem(
        trackerItemId: itemId,
        categoryId: dhikrCategoryId,
        title: 'Wrong section move',
        iconKey: 'checklist',
        colorToken: 'amal',
      ),
      throwsArgumentError,
    );

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((row) => row.id == itemId);

    expect(item.categoryId, dailyAmalCategory.id);
    expect(item.section, TrackerSection.dailyAmal.value);
    expect(item.title, 'Daily Amal item');
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('daily Amal mutation rejects a Dhikr tracker item', () async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dhikr,
      name: 'Dhikr mutation parent',
      iconKey: 'counter',
      colorToken: 'dhikr',
    );

    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: categoryId,
      title: 'SubhanAllah',
      trackerType: TrackerType.counter,
      targetValue: 33,
      iconKey: 'counter',
      colorToken: 'dhikr',
    );

    await clearOutbox();

    await expectLater(
      repository.setDailyAmalCompletion(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        isCompleted: true,
      ),
      throwsArgumentError,
    );

    expect(await database.select(database.dailyAmalLogs).get(), isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('Dhikr mutation rejects a Daily Amal tracker item', () async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Daily Amal mutation parent',
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Daily Amal item',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await clearOutbox();

    await expectLater(
      repository.addDhikrCount(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        amount: 1,
      ),
      throwsArgumentError,
    );

    expect(await database.select(database.dhikrLogs).get(), isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('Reading mutation rejects a Daily Amal tracker item', () async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Daily Amal reading parent',
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Daily Amal item',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await clearOutbox();

    await expectLater(
      repository.setReadingProgress(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        readingType: ReadingType.quran,
        completedValue: 1,
        unit: ReadingUnit.pages,
      ),
      throwsArgumentError,
    );

    expect(await database.select(database.readingLogs).get(), isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('Reflection mutation rejects a Daily Amal tracker item', () async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Daily Amal reflection parent',
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Daily Amal item',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await clearOutbox();

    await expectLater(
      repository.setGunahReflection(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        status: GunahStatus.resisted,
        note: 'Wrong section reflection',
      ),
      throwsArgumentError,
    );

    expect(await database.select(database.gunahLogs).get(), isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('updates tracker item details', () async {
    final categories = await repository.getCategories(TrackerSection.dailyAmal);
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categories.first.id,
      title: 'Old title',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await repository.updateTrackerItem(
      trackerItemId: itemId,
      categoryId: categories.last.id,
      title: 'New title',
      iconKey: 'menu_book',
      colorToken: 'dua',
    );

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == itemId);

    expect(item.title, 'New title');
    expect(item.categoryId, categories.last.id);
    expect(item.iconKey, 'menu_book');
    expect(item.syncStatus, SyncRecordStatuses.pending);
  });

  test(
    'archives category and its active items without deleting logs',
    () async {
      final categoryId = await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Temporary',
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Temporary amal',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await repository.setDailyAmalCompletion(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        isCompleted: true,
      );
      await repository.archiveCategory(categoryId);

      final category = (await database.select(database.trackerCategories).get())
          .singleWhere((category) => category.id == categoryId);
      final item = (await database.select(database.trackerItems).get())
          .singleWhere((item) => item.id == itemId);
      final logs = await database.select(database.dailyAmalLogs).get();

      expect(category.isArchived, isTrue);
      expect(item.isArchived, isTrue);
      expect(logs, hasLength(1));
    },
  );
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
