import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  group('Phase 6 local write outbox operations', () {
    late AppDatabase database;
    late SyncMetadataDao metadataDao;
    late SyncOutboxDao outboxDao;
    late SettingsRepository settingsRepository;
    late TrackerRepository trackerRepository;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      metadataDao = SyncMetadataDao(database);
      outboxDao = SyncOutboxDao(database);
      final deviceIdService = SyncDeviceIdService(
        metadataDao,
        localStore: MemorySyncDeviceIdLocalStore(),
      );
      settingsRepository = SettingsRepository(
        database: database,
        outboxWriter: SyncOutboxWriter(outboxDao),
        deviceIdService: deviceIdService,
        currentUserIdReader: () =>
            metadataDao.getValue(SyncMetadataKeys.currentUserId),
      );
      trackerRepository = buildTestTrackerRepository(
        database: database,
        deviceIdService: deviceIdService,
        outboxWriter: SyncOutboxWriter(outboxDao),
        requireAttachedUserForSync: true,
      );
      await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
      await database.seedInitialData();
      await _clearOutbox(database);
    });

    tearDown(() async {
      await database.close();
    });

    test('create category enqueues tracker_categories upsert', () async {
      final categoryId = await trackerRepository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Phase 6 category',
        iconKey: 'school',
        colorToken: 'amal',
      );

      final category = await _category(database, categoryId);
      final operation = (await outboxDao.getPendingOperations()).single;
      final payload = _payload(operation);

      expect(category.userId, _userId);
      expect(category.syncStatus, SyncRecordStatuses.pending);
      expect(category.sourceDeviceId, isNotNull);
      expect(operation.recordTableName, SyncTableNames.trackerCategories);
      expect(operation.operationType, SyncOperationTypes.upsert);
      expect(operation.recordRemoteId, category.remoteId);
      expect(operation.baseVersion, 0);
      _expectBackendPayload(payload, category.remoteId);
      expect(payload['name'], 'Phase 6 category');
    });

    test('update category enqueues tracker_categories upsert', () async {
      final categoryId = await trackerRepository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Old category',
        iconKey: 'school',
        colorToken: 'amal',
      );
      await _clearOutbox(database);

      await trackerRepository.updateCategory(
        categoryId: categoryId,
        name: 'New category',
        iconKey: 'menu_book',
        colorToken: 'dua',
      );

      final category = await _category(database, categoryId);
      final operation = (await outboxDao.getPendingOperations()).single;
      final payload = _payload(operation);

      expect(category.version, 2);
      expect(category.userId, _userId);
      expect(operation.recordTableName, SyncTableNames.trackerCategories);
      expect(operation.operationType, SyncOperationTypes.upsert);
      expect(operation.baseVersion, 1);
      _expectBackendPayload(payload, category.remoteId);
      expect(payload['name'], 'New category');
      expect(payload['version'], 2);
    });

    test(
      'delete category soft deletes and enqueues tracker_categories delete',
      () async {
        final categoryId = await trackerRepository.createCategory(
          section: TrackerSection.dailyAmal,
          name: 'Delete category',
          iconKey: 'school',
          colorToken: 'amal',
        );
        await _clearOutbox(database);

        await trackerRepository.archiveCategory(categoryId);

        final category = await _category(database, categoryId);
        final operation = (await outboxDao.getPendingOperations()).single;
        final payload = _payload(operation);

        expect(category.deletedAt, isNotNull);
        expect(category.isArchived, isTrue);
        expect(category.userId, _userId);
        expect(operation.recordTableName, SyncTableNames.trackerCategories);
        expect(operation.operationType, SyncOperationTypes.delete);
        expect(operation.baseVersion, 1);
        _expectBackendPayload(payload, category.remoteId);
        expect(payload['deleted_at'], isNotNull);
      },
    );

    test('create tracker item enqueues tracker_items upsert', () async {
      final category = await _firstCategory(
        trackerRepository,
        TrackerSection.dailyAmal,
      );
      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Phase 6 item',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      final item = await _item(database, itemId);
      final operation = (await outboxDao.getPendingOperations()).single;
      final payload = _payload(operation);

      expect(item.userId, _userId);
      expect(item.syncStatus, SyncRecordStatuses.pending);
      expect(item.sourceDeviceId, isNotNull);
      expect(operation.recordTableName, SyncTableNames.trackerItems);
      expect(operation.operationType, SyncOperationTypes.upsert);
      expect(operation.recordRemoteId, item.remoteId);
      expect(operation.baseVersion, 0);
      _expectBackendPayload(payload, item.remoteId);
      expect(payload['title'], 'Phase 6 item');
      expect(payload['category_id'], category.remoteId);
      expect(payload['category_remote_id'], category.remoteId);
    });

    test('update tracker item enqueues tracker_items upsert', () async {
      final category = await _firstCategory(
        trackerRepository,
        TrackerSection.dailyAmal,
      );
      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Old item',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      await _clearOutbox(database);

      await trackerRepository.updateTrackerItem(
        trackerItemId: itemId,
        categoryId: category.id,
        title: 'New item',
        iconKey: 'menu_book',
        colorToken: 'dua',
      );

      final item = await _item(database, itemId);
      final operation = (await outboxDao.getPendingOperations()).single;
      final payload = _payload(operation);

      expect(item.version, 2);
      expect(item.userId, _userId);
      expect(operation.recordTableName, SyncTableNames.trackerItems);
      expect(operation.operationType, SyncOperationTypes.upsert);
      expect(operation.baseVersion, 1);
      _expectBackendPayload(payload, item.remoteId);
      expect(payload['title'], 'New item');
      expect(payload['version'], 2);
    });

    test(
      'delete tracker item soft deletes and enqueues tracker_items delete',
      () async {
        final category = await _firstCategory(
          trackerRepository,
          TrackerSection.dailyAmal,
        );
        final itemId = await trackerRepository.createTrackerItem(
          section: TrackerSection.dailyAmal,
          categoryId: category.id,
          title: 'Delete item',
          trackerType: TrackerType.boolean,
          iconKey: 'checklist',
          colorToken: 'amal',
        );
        await _clearOutbox(database);

        await trackerRepository.archiveTrackerItem(itemId);

        final item = await _item(database, itemId);
        final operation = (await outboxDao.getPendingOperations()).single;
        final payload = _payload(operation);

        expect(item.deletedAt, isNotNull);
        expect(item.isArchived, isTrue);
        expect(item.userId, _userId);
        expect(operation.recordTableName, SyncTableNames.trackerItems);
        expect(operation.operationType, SyncOperationTypes.delete);
        expect(operation.baseVersion, 1);
        _expectBackendPayload(payload, item.remoteId);
        expect(payload['deleted_at'], isNotNull);
      },
    );

    test('app setting update enqueues app_settings upsert', () async {
      await settingsRepository.setSettingValue('app.theme', 'iam_dark');

      final setting = await _setting(database, 'app.theme');
      final operation = (await outboxDao.getPendingOperations()).single;
      final payload = _payload(operation);

      expect(setting.userId, _userId);
      expect(setting.syncStatus, SyncRecordStatuses.pending);
      expect(setting.sourceDeviceId, isNotNull);
      expect(operation.recordTableName, SyncTableNames.appSettings);
      expect(operation.operationType, SyncOperationTypes.upsert);
      expect(operation.recordRemoteId, setting.remoteId);
      expect(operation.baseVersion, 0);
      _expectBackendPayload(payload, setting.remoteId);
      expect(payload['key'], 'app.theme');
      expect(payload['value'], 'iam_dark');
    });

    test('DB update and outbox insert are atomic', () async {
      await settingsRepository.setSettingValue('app.theme', 'iam_light');
      await _clearOutbox(database);
      final before = await _setting(database, 'app.theme');
      final failingRepository = SettingsRepository(
        database: database,
        outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
        deviceIdService: SyncDeviceIdService(
          metadataDao,
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
        currentUserIdReader: () =>
            metadataDao.getValue(SyncMetadataKeys.currentUserId),
      );

      await expectLater(
        failingRepository.setSettingValue('app.theme', 'iam_dark'),
        throwsStateError,
      );

      final after = await _setting(database, 'app.theme');
      expect(after.value, before.value);
      expect(after.updatedAt, before.updatedAt);
      expect(after.version, before.version);
      expect(await outboxDao.getPendingOperations(), isEmpty);
    });
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';

Future<void> _clearOutbox(AppDatabase database) {
  return database.delete(database.syncOutbox).go();
}

Future<TrackerCategory> _category(AppDatabase database, String id) {
  return (database.select(
    database.trackerCategories,
  )..where((row) => row.id.equals(id))).getSingle();
}

Future<TrackerItem> _item(AppDatabase database, String id) {
  return (database.select(
    database.trackerItems,
  )..where((row) => row.id.equals(id))).getSingle();
}

Future<AppSetting> _setting(AppDatabase database, String key) {
  return (database.select(
    database.appSettings,
  )..where((row) => row.key.equals(key))).getSingle();
}

Future<TrackerCategory> _firstCategory(
  TrackerRepository repository,
  TrackerSection section,
) async {
  return (await repository.getCategories(section)).first;
}

Map<String, dynamic> _payload(SyncOutboxData operation) {
  return jsonDecode(operation.payloadJson) as Map<String, dynamic>;
}

void _expectBackendPayload(Map<String, dynamic> payload, String remoteId) {
  expect(payload['remote_id'], remoteId);
  expect(payload['user_id'], _userId);
  expect(payload['created_at'], isA<String>());
  expect(payload['updated_at'], isA<String>());
  expect(payload, contains('deleted_at'));
  expect(payload['version'], isA<int>());
  expect(payload['source_device_id'], isA<String>());
  expect(payload, isNot(contains('remoteId')));
  expect(payload, isNot(contains('userId')));
  expect(payload, isNot(contains('createdAt')));
  expect(payload, isNot(contains('updatedAt')));
  expect(payload, isNot(contains('deletedAt')));
  expect(payload, isNot(contains('sourceDeviceId')));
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

  @override
  Future<void> enqueueDelete({
    required String tableName,
    required String recordRemoteId,
    required int baseVersion,
    Map<String, dynamic>? payloadJson,
  }) async {
    throw StateError('forced outbox failure');
  }
}
