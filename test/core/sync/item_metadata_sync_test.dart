import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/bootstrap_restore_table_mapper.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_conflict_resolver.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/item_metadata_sync.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/tracker_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Item metadata on the sync wire (CLAUDE.md section 82).
void main() {
  group('ItemMetadataSync', () {
    test('decode reads strings and maps, else {}', () {
      expect(ItemMetadataSync.decode('{"a":1}'), {'a': 1});
      expect(ItemMetadataSync.decode({'a': 1}), {'a': 1});
      expect(ItemMetadataSync.decode(null), isEmpty);
      expect(ItemMetadataSync.decode(''), isEmpty);
      expect(ItemMetadataSync.decode('[1]'), isEmpty);
      expect(ItemMetadataSync.decode('not json'), isEmpty);
    });

    test('fromRemote prefers metadata_json, then what older builds sent', () {
      final direct = ItemMetadataSync.fromRemote({
        'metadata_json': {'duaId': 'a'},
        'schedule_json': {'duaId': 'b'},
      }, tableName: SyncTableNames.trackerItems)!;
      expect(direct.values, {'duaId': 'a'});
      expect(direct.complete, isTrue);

      final schedule = ItemMetadataSync.fromRemote({
        'metadata_json': <String, dynamic>{},
        'schedule_json': {'duaId': 'b'},
      }, tableName: SyncTableNames.trackerItems)!;
      expect(schedule.values, {'duaId': 'b'});
      expect(schedule.complete, isTrue);

      final copied = ItemMetadataSync.fromRemote({
        'metadata_json': <String, dynamic>{},
        'arabic_text': 'text',
        'translation': '',
        'schedule_json': {'days': 1},
      }, tableName: SyncTableNames.dhikrItems)!;
      expect(copied.values, {
        'arabic_text': 'text',
        'schedule_json': {'days': 1},
      });
      expect(copied.complete, isFalse);

      expect(
        ItemMetadataSync.fromRemote({
          'metadata_json': <String, dynamic>{},
          'schedule_json': <String, dynamic>{},
        }, tableName: SyncTableNames.trackerItems),
        isNull,
      );
      expect(
        ItemMetadataSync.fromRemote({
          'metadata_json': null,
        }, tableName: SyncTableNames.readingItems),
        isNull,
      );
    });

    test('merge never clears the phone metadata and keeps identity keys', () {
      const local = '{"source":"dua","duaId":"d1","slot_targets":{"x":3}}';
      expect(ItemMetadataSync.merge(local, null), local);
      expect(ItemMetadataSync.merge(null, null), isNull);
      expect(ItemMetadataSync.merge('{}', null), isNull);

      final complete = ItemMetadataSync.merge(
        local,
        const RemoteItemMetadata({
          'slot_sort_orders': {'x': 10},
        }, complete: true),
      );
      expect(jsonDecode(complete!), {
        'slot_sort_orders': {'x': 10},
        'source': 'dua',
        'duaId': 'd1',
      });

      final partial = ItemMetadataSync.merge(
        local,
        const RemoteItemMetadata({'arabic_text': 'new'}, complete: false),
      );
      expect(jsonDecode(partial!), {
        'source': 'dua',
        'duaId': 'd1',
        'slot_targets': {'x': 3},
        'arabic_text': 'new',
      });
    });

    test('fill adds only the keys the phone lacks', () {
      final filled = ItemMetadataSync.fill(
        '{"slot_sort_orders":{"x":1}}',
        const RemoteItemMetadata({
          'duaId': 'd1',
          'slot_sort_orders': {'x': 9},
        }, complete: true),
      );
      expect(jsonDecode(filled!), {
        'duaId': 'd1',
        'slot_sort_orders': {'x': 1},
      });
      expect(ItemMetadataSync.fill(null, null), isNull);
    });

    test('sameMetadata ignores key order', () {
      expect(
        ItemMetadataSync.sameMetadata(
          '{"a":1,"b":{"c":2,"d":3}}',
          '{"b":{"d":3,"c":2},"a":1}',
        ),
        isTrue,
      );
      expect(ItemMetadataSync.sameMetadata('{"a":1}', '{"a":2}'), isFalse);
      expect(ItemMetadataSync.sameMetadata(null, '{}'), isTrue);
    });
  });

  group('push', () {
    PendingSyncOperation op(String tableName, Map<String, dynamic> payload) =>
        PendingSyncOperation(
          operationId: '123e4567-e89b-12d3-a456-426614174000',
          tableName: tableName,
          recordRemoteId: '123e4567-e89b-12d3-a456-426614174001',
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          payloadJson: jsonEncode(payload),
          createdAt: DateTime.utc(2026),
        );
    Map<String, dynamic> sent(PendingSyncOperation operation) =>
        jsonDecode(operation.toJson()['payloadJson'] as String)
            as Map<String, dynamic>;

    test('metadata_json is sent as an object', () {
      expect(
        sent(
          op(SyncTableNames.dhikrItems, {'metadata_json': '{"a":1}'}),
        )['metadata_json'],
        {'a': 1},
      );
      expect(
        sent(
          op(SyncTableNames.readingItems, {'metadata_json': null}),
        )['metadata_json'],
        <String, dynamic>{},
      );
    });

    test('an operation queued by an older build sends its schedule_json as '
        'metadata_json', () {
      final payload = sent(
        op(SyncTableNames.trackerItems, {
          'schedule_json': {'duaId': 'd1'},
        }),
      );
      expect(payload['metadata_json'], {'duaId': 'd1'});
      expect(
        sent(
          op(SyncTableNames.dhikrItems, {
            'schedule_json': {'days': 1},
          }),
        ).containsKey('metadata_json'),
        isFalse,
      );
    });
  });

  group('pull, restore and conflicts', () {
    late AppDatabase database;
    late TrackerRepository repository;
    late Phase7SyncRemoteApplier applier;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      repository = buildTestTrackerRepository(database: database);
      applier = Phase7SyncRemoteApplier(database);
      await database.seedInitialData();
    });

    tearDown(() => database.close());

    Future<TrackerItem> itemById(String id) => (database.select(
      database.trackerItems,
    )..where((item) => item.id.equals(id))).getSingle();

    /// A dua item as a synced phone has it (version 3).
    Future<TrackerItem> syncedDuaItem({String section = 'daily_amal'}) async {
      final dua = (await database.select(database.duaEntries).get()).first;
      final id = (await repository.addDuaToRoutine(
        dua,
        RoutineTimeKey.builtin(RoutineSlot.afterIsha),
      )).trackerItemId;
      await (database.update(
        database.trackerItems,
      )..where((item) => item.id.equals(id))).write(
        TrackerItemsCompanion(
          section: Value(section),
          syncStatus: const Value(SyncRecordStatuses.synced),
          version: const Value(3),
        ),
      );
      await database.delete(database.syncOutbox).go();
      return itemById(id);
    }

    Future<Map<String, dynamic>> rowOf(
      TrackerItem item,
      Map<String, dynamic> metadataColumns, {
      String? remoteId,
    }) async {
      final category = await (database.select(
        database.trackerCategories,
      )..where((c) => c.id.equals(item.categoryId))).getSingle();
      return {
        'id': remoteId ?? item.remoteId,
        'remote_id': remoteId ?? item.remoteId,
        'user_id': null,
        'created_at': '2026-11-01T10:00:00.000Z',
        'updated_at': '2026-11-02T10:00:00.000Z',
        'deleted_at': null,
        'version': 4,
        'server_version': 50,
        'section': item.section,
        'category_id': category.remoteId,
        'category_remote_id': category.remoteId,
        'title': item.title,
        'description': null,
        'tracker_type': 'boolean',
        'target_value': null,
        'unit': null,
        'icon_key': 'menu_book',
        'color_token': 'amal',
        'sort_order': 1,
        'is_default': false,
        'is_favorite': false,
        'is_archived': false,
        'reminder_enabled': false,
        'routine_slot': item.routineSlot,
        ...metadataColumns,
      };
    }

    Future<void> pull(
      TrackerItem item,
      Map<String, dynamic> metadataColumns, {
      String tableName = SyncTableNames.trackerItems,
      String? remoteId,
    }) async {
      final row = await rowOf(item, metadataColumns, remoteId: remoteId);
      await applier.applyChanges([
        SyncPullChange(
          tableName: tableName,
          remoteId: row['remote_id'] as String,
          operation: SyncOperationType.upsert,
          serverVersion: 50,
          version: 4,
          deletedAt: null,
          payload: row,
        ),
      ], lastSyncedAt: DateTime.utc(2026, 11, 17));
    }

    Future<List<SyncOutboxData>> outbox() =>
        database.select(database.syncOutbox).get();

    test('a row without metadata keeps the phone metadata and pushes it '
        'back', () async {
      final item = await syncedDuaItem();
      final before = ItemMetadataSync.decode(item.metadataJson);
      expect(before['source'], 'dua');

      await pull(item, {
        'metadata_json': <String, dynamic>{},
        'schedule_json': <String, dynamic>{},
      });

      final after = await itemById(item.id);
      expect(ItemMetadataSync.decode(after.metadataJson), before);
      expect(after.syncStatus, SyncRecordStatuses.pending);
      expect(after.version, 5);

      final ops = await outbox();
      expect(ops, hasLength(1));
      expect(ops.single.recordTableName, SyncTableNames.trackerItems);
      expect(ops.single.baseVersion, 4);
      final payload = jsonDecode(ops.single.payloadJson) as Map;
      expect(payload['metadata_json'], before);
    });

    test('schedule_json of older builds is read', () async {
      final item = await syncedDuaItem();
      final schedule = {
        'source': 'dua',
        'duaId': 'masnun_dua_01_sleep',
        'slot_sort_orders': {'after_isha': 52},
      };
      await pull(item, {
        'metadata_json': <String, dynamic>{},
        'schedule_json': schedule,
      });

      final after = ItemMetadataSync.decode(
        (await itemById(item.id)).metadataJson,
      );
      expect(after['duaId'], 'masnun_dua_01_sleep');
      expect(after['slot_sort_orders'], {'after_isha': 52});
      expect(after['sourceReference'], isNotNull);
    });

    test(
      'metadata_json wins and keeps identity keys, with nothing to push',
      () async {
        final item = await syncedDuaItem();
        final before = ItemMetadataSync.decode(item.metadataJson);
        await pull(item, {
          'metadata_json': {
            'slot_targets': {'after_isha': 33},
          },
          'schedule_json': <String, dynamic>{},
        });

        final after = await itemById(item.id);
        expect(ItemMetadataSync.decode(after.metadataJson), {
          'slot_targets': {'after_isha': 33},
          'source': before['source'],
          'duaId': before['duaId'],
          'sourceReference': before['sourceReference'],
        });
        expect(after.syncStatus, SyncRecordStatuses.synced);
        expect(await outbox(), isEmpty);
      },
    );

    test('a dhikr row with only copied columns is laid over the phone '
        'metadata', () async {
      final item = await syncedDuaItem(section: 'dhikr');
      final before = ItemMetadataSync.decode(item.metadataJson);
      await pull(item, {
        'metadata_json': null,
        'arabic_text': 'new text',
      }, tableName: SyncTableNames.dhikrItems);

      final after = ItemMetadataSync.decode(
        (await itemById(item.id)).metadataJson,
      );
      expect(after, {...before, 'arabic_text': 'new text'});
      final ops = await outbox();
      expect(ops.single.recordTableName, SyncTableNames.dhikrItems);
    });

    test('a new item takes the metadata of its row', () async {
      final template = await syncedDuaItem();
      const newRemoteId = '6c1f2a3b-4d5e-4f60-8a71-92b3c4d5e6f7';
      await pull(template, {
        'metadata_json': <String, dynamic>{},
        'schedule_json': {'source': 'dua', 'duaId': 'x'},
      }, remoteId: newRemoteId);

      final inserted = await (database.select(
        database.trackerItems,
      )..where((item) => item.remoteId.equals(newRemoteId))).getSingle();
      expect(ItemMetadataSync.decode(inserted.metadataJson), {
        'source': 'dua',
        'duaId': 'x',
      });
    });

    test('restore passes the server row metadata as it is', () async {
      final item = await syncedDuaItem();
      final row = await rowOf(item, {
        'metadata_json': <String, dynamic>{},
        'schedule_json': {'source': 'dua', 'duaId': 'x'},
        'arabic_text': 'text',
        'user_id': '11111111-1111-4111-a111-111111111111',
      });
      const mapper = BootstrapRestoreTableMapper();
      final tracker = mapper.trackerItemChange(
        row,
        authenticatedUserId: '11111111-1111-4111-a111-111111111111',
        deviceId: '22222222-2222-4222-a222-222222222222',
      );
      expect(tracker.payload['schedule_json'], {'source': 'dua', 'duaId': 'x'});
      expect(tracker.payload['metadata_json'], isEmpty);

      final dhikr = mapper.trackerItemChange(
        row,
        authenticatedUserId: '11111111-1111-4111-a111-111111111111',
        deviceId: '22222222-2222-4222-a222-222222222222',
        tableName: SyncTableNames.dhikrItems,
      );
      expect(dhikr.payload['arabic_text'], 'text');
    });

    test('a conflict keeps the phone metadata the server row lacks', () async {
      final item = await syncedDuaItem();
      final before = ItemMetadataSync.decode(item.metadataJson);
      final writer = SyncOutboxWriter(SyncOutboxDao(database));
      await writer.enqueueUpsert(
        tableName: SyncTableNames.trackerItems,
        recordRemoteId: item.remoteId,
        payloadJson: const TrackerSyncMapper().itemToPayload(item),
        baseVersion: 3,
      );
      final op = (await outbox()).single;
      final server = await rowOf(item, {
        'metadata_json': <String, dynamic>{},
        'schedule_json': <String, dynamic>{},
      });

      await SyncConflictResolver(
        database: database,
        outboxWriter: writer,
      ).resolveConflict(
        SyncPushConflict(
          operationId: op.operationId,
          tableName: SyncTableNames.trackerItems,
          recordRemoteId: item.remoteId,
          operationType: SyncOperationType.upsert,
          baseVersion: 3,
          serverVersion: 4,
          localPayload: jsonDecode(op.payloadJson) as Map<String, dynamic>,
          serverPayload: server,
          resolutionHint: 'version_mismatch',
        ),
      );

      final after = await itemById(item.id);
      expect(ItemMetadataSync.decode(after.metadataJson), before);
    });

    test('push sends the whole metadata as metadata_json', () async {
      final item = await syncedDuaItem();
      final payload = const TrackerSyncMapper().itemToPayload(item);
      expect(
        payload['metadata_json'],
        ItemMetadataSync.decode(item.metadataJson),
      );
    });
  });
}
