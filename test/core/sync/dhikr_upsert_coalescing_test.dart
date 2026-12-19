import 'dart:convert';

import 'package:drift/drift.dart' show CustomExpression, OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_batcher.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

const _deviceId = '123e4567-e89b-42d3-a456-426614174099';
const _itemRemoteId = '123e4567-e89b-42d3-a456-426614174001';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late TrackerRepository trackerRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    trackerRepository = TrackerRepository(
      database: database,
      idGenerator: IdGenerator(),
      outboxWriter: SyncOutboxWriter(outboxDao),
      deviceIdService: deviceIdService,
    );
    await deviceIdService.getOrCreateDeviceId();
    await database
        .into(database.trackerItems)
        .insert(
          TrackerItemsCompanion.insert(
            id: 'item_1',
            remoteId: const Value(_itemRemoteId),
            section: 'dhikr',
            categoryId: 'cat_1',
            title: 'SubhanAllah',
            trackerType: 'counter',
            iconKey: 'beads',
            colorToken: 'teal',
            sortOrder: 1,
            syncStatus: const Value('synced'),
            version: const Value(1),
          ),
        );
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> tap(int times) async {
    for (var i = 0; i < times; i++) {
      await trackerRepository.addDhikrCount(
        trackerItemId: 'item_1',
        date: DateTime.now(),
        amount: 1,
      );
    }
  }

  Future<List<SyncOutboxData>> inInsertOrder() {
    return (database.select(database.syncOutbox)
          ..where((tbl) => tbl.status.equals(SyncOutboxStatuses.pending))
          ..orderBy([
            (_) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
          ]))
        .get();
  }

  test('33 taps on one dhikr are pushed as one operation', () async {
    await tap(33);
    expect(await outboxDao.getPendingOperations(limit: 100), hasLength(33));

    final request = await SyncBatcher(
      outboxDao,
      database: database,
    ).buildNextPushRequest(deviceId: _deviceId);

    expect(request.operations, hasLength(1));
    final op = request.operations.single;
    expect(op.tableName, SyncTableNames.dhikrLogs);
    expect(op.baseVersion, 0);
    expect(jsonDecode(op.payloadJson)['completed_count'], 33);
    expect(await outboxDao.getPendingOperations(limit: 100), hasLength(1));
  });

  test('keeps the oldest base version and the newest payload', () async {
    await tap(5);
    final first = (await inInsertOrder()).first;
    // The first tap reached the server already.
    await outboxDao.updateOperationStatus(
      operationId: first.operationId,
      status: SyncOutboxStatuses.synced,
    );
    final pendingBefore = await inInsertOrder();
    expect(pendingBefore, hasLength(4));

    final removed = await outboxDao.coalescePendingUpserts();

    expect(removed, 3);
    final pending = await outboxDao.getPendingOperations();
    expect(pending, hasLength(1));
    expect(pending.single.baseVersion, pendingBefore.first.baseVersion);
    expect(pending.single.operationId, pendingBefore.last.operationId);
    expect(jsonDecode(pending.single.payloadJson)['completed_count'], 5);
  });

  test('a tap queued after coalescing stays its own operation', () async {
    await tap(3);
    await outboxDao.coalescePendingUpserts();
    await tap(1);

    final pending = await inInsertOrder();
    expect(pending, hasLength(2));
    expect(jsonDecode(pending.last.payloadJson)['completed_count'], 4);
  });

  test('leaves a row alone when it also has a pending delete', () async {
    await tap(2);
    final log = await database.select(database.dhikrLogs).getSingle();
    await SyncOutboxWriter(outboxDao).enqueueDelete(
      tableName: SyncTableNames.dhikrLogs,
      recordRemoteId: log.remoteId,
      baseVersion: log.version,
    );

    expect(await outboxDao.coalescePendingUpserts(), 0);
    expect(await outboxDao.getPendingOperations(), hasLength(3));
  });

  test('other tables are not coalesced', () async {
    for (var i = 0; i < 3; i++) {
      await SyncOutboxWriter(outboxDao).enqueueUpsert(
        tableName: SyncTableNames.kazaTrackers,
        recordRemoteId: '123e4567-e89b-42d3-a456-426614174055',
        payloadJson: {'index': i},
        baseVersion: i,
      );
    }

    expect(await outboxDao.coalescePendingUpserts(), 0);
    expect(await outboxDao.getPendingOperations(), hasLength(3));
  });
}
