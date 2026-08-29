import 'dart:convert';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late SyncOutboxWriter outboxWriter;
  late SyncDeviceIdService deviceIdService;
  late TrackerRepository trackerRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    outboxWriter = SyncOutboxWriter(outboxDao);
    deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    trackerRepository = TrackerRepository(
      database: database,
      idGenerator: IdGenerator(),
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    await deviceIdService.getOrCreateDeviceId();
  });

  tearDown(() async {
    await database.close();
  });

  group('Dhikr Sync Repository & Transaction Tests', () {
    test('1. Create dhikr item enqueues upsert', () async {
      // Create category first
      final catId = 'cat_1';
      await database
          .into(database.trackerCategories)
          .insert(
            TrackerCategoriesCompanion.insert(
              id: catId,
              remoteId: const Value('123e4567-e89b-42d3-a456-426614174000'),
              name: 'Dhikr',
              section: 'dhikr',
              iconKey: 'beads',
              colorToken: 'teal',
              sortOrder: 1,
              syncStatus: const Value('pending'),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ),
          );

      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: catId,
        title: 'SubhanAllah',
        trackerType: TrackerType.counter,
        iconKey: 'beads',
        colorToken: 'teal',
      );

      final item = await (database.select(
        database.trackerItems,
      )..where((t) => t.id.equals(itemId))).getSingle();

      expect(item.title, 'SubhanAllah');
      expect(item.syncStatus, 'pending');

      final ops = await outboxDao.getPendingOperations();
      expect(ops, hasLength(1));
      final op = ops.first;
      expect(op.recordTableName, 'dhikr_items');
      expect(op.operationType, 'upsert');
      expect(op.baseVersion, 0);

      final payload = jsonDecode(op.payloadJson);
      expect(payload['remote_id'], op.recordRemoteId);
      expect(payload['title'], 'SubhanAllah');
      expect(payload['version'], 1);
    });

    test('2. Update dhikr item enqueues upsert', () async {
      final catId = 'cat_1';
      final itemId = 'item_1';
      final remoteId = '123e4567-e89b-42d3-a456-426614174001';

      await database
          .into(database.trackerCategories)
          .insert(
            TrackerCategoriesCompanion.insert(
              id: catId,
              name: 'Dhikr',
              section: 'dhikr',
              iconKey: 'beads',
              colorToken: 'teal',
              sortOrder: 1,
              syncStatus: const Value('pending'),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ),
          );

      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: itemId,
              remoteId: Value(remoteId),
              section: 'dhikr',
              categoryId: catId,
              title: 'SubhanAllah',
              trackerType: 'counter',
              iconKey: 'beads',
              colorToken: 'teal',
              sortOrder: 1,
              syncStatus: const Value('pending'),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
              version: const Value(1),
            ),
          );

      await trackerRepository.updateTrackerItem(
        trackerItemId: itemId,
        categoryId: catId,
        title: 'Alhamdulillah',
        iconKey: 'beads',
        colorToken: 'teal',
      );

      final item = await (database.select(
        database.trackerItems,
      )..where((t) => t.id.equals(itemId))).getSingle();

      expect(item.title, 'Alhamdulillah');
      expect(item.version, 2);

      final ops = await outboxDao.getPendingOperations();
      expect(ops, hasLength(1));
      final op = ops.first;
      expect(op.recordTableName, 'dhikr_items');
      expect(op.operationType, 'upsert');
      expect(op.baseVersion, 1);

      final payload = jsonDecode(op.payloadJson);
      expect(payload['title'], 'Alhamdulillah');
      expect(payload['version'], 2);
    });

    test('3. Delete dhikr item soft-deletes and enqueues delete', () async {
      final catId = 'cat_1';
      final itemId = 'item_1';
      final remoteId = '123e4567-e89b-42d3-a456-426614174001';

      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: itemId,
              remoteId: Value(remoteId),
              section: 'dhikr',
              categoryId: catId,
              title: 'SubhanAllah',
              trackerType: 'counter',
              iconKey: 'beads',
              colorToken: 'teal',
              sortOrder: 1,
              syncStatus: const Value('pending'),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
              version: const Value(1),
            ),
          );

      await trackerRepository.archiveTrackerItem(itemId);

      final item = await (database.select(
        database.trackerItems,
      )..where((t) => t.id.equals(itemId))).getSingle();

      expect(item.isArchived, true);
      expect(item.deletedAt, isNotNull);
      expect(item.version, 2);

      final ops = await outboxDao.getPendingOperations();
      expect(ops, hasLength(1));
      final op = ops.first;
      expect(op.recordTableName, 'dhikr_items');
      expect(op.operationType, 'delete');
      expect(op.baseVersion, 1);
    });

    test(
      '4. Increment/decrement/reset dhikr count enqueues upsert and manages remoteId/version',
      () async {
        final catId = 'cat_1';
        final itemId = 'item_1';

        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: itemId,
                remoteId: const Value('123e4567-e89b-42d3-a456-426614174001'),
                section: 'dhikr',
                categoryId: catId,
                title: 'SubhanAllah',
                trackerType: 'counter',
                iconKey: 'beads',
                colorToken: 'teal',
                sortOrder: 1,
                syncStatus: const Value('pending'),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
                version: const Value(1),
              ),
            );

        // Increment (existing == null)
        await trackerRepository.addDhikrCount(
          trackerItemId: itemId,
          date: DateTime.now(),
          amount: 33,
        );

        final logs = await database.select(database.dhikrLogs).get();
        expect(logs, hasLength(1));
        final log = logs.first;
        expect(log.completedCount, 33);
        expect(
          log.remoteId,
          isNotEmpty,
        ); // Newly created dhikr log has remoteId
        expect(log.version, 1);

        final ops = await outboxDao.getPendingOperations();
        expect(ops, hasLength(1));
        final op = ops.first;
        expect(op.recordTableName, 'dhikr_logs');
        expect(op.operationType, 'upsert');
        expect(op.baseVersion, 0);
        final payload = jsonDecode(op.payloadJson);
        expect(
          payload['dhikr_item_remote_id'],
          '123e4567-e89b-42d3-a456-426614174001',
        );
        expect(
          payload['dhikr_item_id'],
          '123e4567-e89b-42d3-a456-426614174001',
        );
        expect(payload['dhikr_item_id'], isNot(itemId));
        expect(payload['completed_count'], 33);
        expect(payload.containsKey('current_count'), isFalse);

        // Decrement (existing != null)
        await trackerRepository.addDhikrCount(
          trackerItemId: itemId,
          date: DateTime.now(),
          amount: -10,
        );

        final logAfterDec = await database
            .select(database.dhikrLogs)
            .getSingle();
        expect(logAfterDec.completedCount, 23);
        expect(logAfterDec.version, 2);

        final opsAfterDec = await outboxDao.getPendingOperations();
        expect(opsAfterDec, hasLength(2));
        final opDec = opsAfterDec.last;
        expect(opDec.baseVersion, 1);
        final decPayload = jsonDecode(opDec.payloadJson);
        expect(decPayload['version'], 2);

        // Reset count enqueues upsert
        await trackerRepository.setDhikrCount(
          trackerItemId: itemId,
          date: DateTime.now(),
          completedCount: 0,
        );

        final logAfterReset = await database
            .select(database.dhikrLogs)
            .getSingle();
        expect(logAfterReset.completedCount, 0);
        expect(logAfterReset.version, 3);

        final opsAfterReset = await outboxDao.getPendingOperations();
        expect(opsAfterReset, hasLength(3));
        final opReset = opsAfterReset.last;
        expect(opReset.baseVersion, 2);
      },
    );

    test('8. Transaction rollback works', () async {
      final catId = 'cat_1';
      final itemId = 'item_1';

      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: itemId,
              remoteId: const Value('123e4567-e89b-42d3-a456-426614174001'),
              section: 'dhikr',
              categoryId: catId,
              title: 'SubhanAllah',
              trackerType: 'counter',
              iconKey: 'beads',
              colorToken: 'teal',
              sortOrder: 1,
              syncStatus: const Value('pending'),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
              version: const Value(1),
            ),
          );

      try {
        await database.transaction(() async {
          // Normal local mutation
          await trackerRepository.addDhikrCount(
            trackerItemId: itemId,
            date: DateTime.now(),
            amount: 33,
          );

          // Force failure in outbox
          await outboxWriter.enqueueUpsert(
            tableName: ' ',
            recordRemoteId: '123e4567-e89b-42d3-a456-426614174002',
            payloadJson: {},
            baseVersion: 0,
          );
        });
      } catch (_) {}

      // Verify log was not inserted due to rollback
      final logs = await database.select(database.dhikrLogs).get();
      expect(logs, isEmpty);
    });
  });
}
