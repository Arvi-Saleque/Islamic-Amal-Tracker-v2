import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/bootstrap_restore_table_mapper.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_conflict_resolver.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/phase6_sync_tables.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/phase7_pull_tables.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/data/day_planner_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/data/sync/planner_sync.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';

const _userId = '11111111-1111-4111-8111-111111111111';

// The payload keys migrations 0060 and 0061 accept (sync_push_planner_v1).
const _commonKeys = {
  'remote_id',
  'created_at',
  'updated_at',
  'deleted_at',
  'version',
};
const _serverKeys = {
  'life_categories': {
    'name',
    'icon_key',
    'color_key',
    'sort_order',
    'is_archived',
    'metadata_json',
  },
  'plan_blocks': {
    'title',
    'note',
    'category',
    'start_anchor',
    'start_minutes',
    'end_anchor',
    'end_minutes',
    'weekdays_mask',
    'on_date',
    'reminder_offset_minutes',
    'sort_order',
    'is_archived',
    'metadata_json',
    'builtin_key',
  },
  'block_day_statuses': {'block_id', 'day', 'status', 'note', 'metadata_json'},
};

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  DayPlannerRepository repo({String? userId = _userId}) => DayPlannerRepository(
    database,
    clock: () => DateTime.utc(2026, 10, 28, 6),
    deviceIdService: SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    ),
    currentUserIdReader: () async => userId,
  );

  // In insertion order (the outbox id is a uuid).
  Future<List<SyncOutboxData>> outbox() async {
    final ids = [
      for (final row
          in await database
              .customSelect('SELECT id FROM sync_outbox ORDER BY rowid')
              .get())
        row.read<String>('id'),
    ];
    final all = await database.select(database.syncOutbox).get();
    return [for (final id in ids) all.firstWhere((o) => o.id == id)];
  }

  Map<String, dynamic> payloadOf(SyncOutboxData op) =>
      jsonDecode(op.payloadJson) as Map<String, dynamic>;

  test('the planner tables are registered for push and pull', () {
    for (final table in PlannerSyncTables.all) {
      expect(SyncTableNames.isAllowed(table), isTrue, reason: table);
      expect(Phase6SyncTables.isAllowed(table), isTrue, reason: table);
      expect(Phase7PullTables.isAllowed(table), isTrue, reason: table);
      expect(SyncableTable.fromWireName(table).wireName, table);
    }
    expect(
      Phase7PullTables.applyPriority('life_categories'),
      lessThan(Phase7PullTables.applyPriority('plan_blocks')),
    );
    expect(
      Phase7PullTables.applyPriority('plan_blocks'),
      lessThan(Phase7PullTables.applyPriority('block_day_statuses')),
    );
  });

  group('repository writes', () {
    test('a guest keeps everything local', () async {
      final r = repo(userId: null);
      await r.addCategory(name: 'Hifz', iconKey: 'book', colorKey: 'accent');
      await r.saveBlock(
        title: 'Math',
        category: 'study',
        start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 540),
        end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
        repeat: const PlanRepeat(),
      );
      expect(await outbox(), isEmpty);
      final block = await database.select(database.planBlocks).getSingle();
      expect(block.syncStatus, SyncRecordStatuses.localOnly);
      expect(block.userId, isNull);
    });

    test('signed in: every change is queued with an allowed payload', () async {
      final r = repo();
      final categoryId = await r.addCategory(
        name: 'Hifz',
        iconKey: 'book',
        colorKey: 'soft',
      );
      final blockId = await r.saveBlock(
        title: 'Quran hifz',
        category: categoryId,
        start: const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: 20),
        end: const PlanTimePoint(anchor: PlanAnchor.sunrise, minutes: 0),
        repeat: PlanRepeat(onDate: DateTime(2026, 11, 2)),
      );
      await r.setStatus(blockId, DateTime(2026, 10, 28), BlockDayState.done);

      final ops = await outbox();
      expect(ops.map((o) => o.recordTableName), [
        'life_categories',
        'plan_blocks',
        'block_day_statuses',
      ]);
      for (final op in ops) {
        final payload = payloadOf(op);
        final allowed = {..._commonKeys, ..._serverKeys[op.recordTableName]!};
        expect(
          payload.keys.toSet().difference(allowed),
          isEmpty,
          reason: '${op.recordTableName} sends a key the server refuses',
        );
        expect(payload['remote_id'], op.recordRemoteId);
        expect(op.baseVersion, 0);
      }
      final category = await database
          .select(database.lifeCategories)
          .getSingle();
      final block = await database.select(database.planBlocks).getSingle();
      expect(category.remoteId, category.id);
      expect(block.remoteId, block.id);
      expect(block.userId, _userId);
      expect(block.syncStatus, SyncRecordStatuses.pending);

      final blockPayload = payloadOf(ops[1]);
      expect(blockPayload['category'], category.remoteId);
      expect(blockPayload['start_anchor'], 'fajr');
      expect(blockPayload['on_date'], '2026-11-02');
      final statusPayload = payloadOf(ops[2]);
      expect(statusPayload['block_id'], block.remoteId);
      expect(statusPayload['day'], '2026-10-28');
      expect(statusPayload['status'], 'done');
    });

    test(
      'edits send the synced version; delete and clear send deletes',
      () async {
        final r = repo();
        final blockId = await r.saveBlock(
          title: 'Math',
          category: 'study',
          start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 540),
          end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
          repeat: const PlanRepeat(),
        );
        // As if the first upload was accepted with server version 1.
        await (database.update(database.planBlocks)).write(
          const PlanBlocksCompanion(
            syncStatus: Value(SyncRecordStatuses.synced),
          ),
        );
        await r.saveBlock(
          id: blockId,
          title: 'Physics',
          category: 'study',
          start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 540),
          end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
          repeat: const PlanRepeat(),
        );
        await r.setStatus(blockId, DateTime(2026, 10, 28), BlockDayState.done);
        await r.setStatus(blockId, DateTime(2026, 10, 28), null);
        await r.deleteBlock(blockId);

        final ops = await outbox();
        expect(
          ops.map(
            (o) => '${o.recordTableName}:${o.operationType}:${o.baseVersion}',
          ),
          [
            'plan_blocks:upsert:0',
            'plan_blocks:upsert:1',
            'block_day_statuses:upsert:0',
            'block_day_statuses:delete:1',
            'plan_blocks:delete:2',
          ],
        );
        expect(payloadOf(ops.last)['deleted_at'], isNotNull);
      },
    );

    test(
      'clearing a status that never left the phone queues nothing',
      () async {
        final guest = repo(userId: null);
        final blockId = await guest.saveBlock(
          title: 'Math',
          category: 'study',
          start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 540),
          end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
          repeat: const PlanRepeat(),
        );
        await guest.setStatus(
          blockId,
          DateTime(2026, 10, 28),
          BlockDayState.done,
        );
        await repo().setStatus(blockId, DateTime(2026, 10, 28), null);
        expect(await outbox(), isEmpty);
      },
    );
  });

  group('adoption', () {
    test(
      'guest rows go to the account; deleted ones are not uploaded',
      () async {
        final guest = repo(userId: null);
        final categoryId = await guest.addCategory(
          name: 'Hifz',
          iconKey: 'book',
          colorKey: 'accent',
        );
        final keep = await guest.saveBlock(
          title: 'Keep',
          category: categoryId,
          start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 540),
          end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
          repeat: const PlanRepeat(),
        );
        final gone = await guest.saveBlock(
          title: 'Gone',
          category: 'study',
          start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
          end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 660),
          repeat: const PlanRepeat(),
        );
        await guest.deleteBlock(gone);
        await guest.setStatus(
          keep,
          DateTime(2026, 10, 28),
          BlockDayState.partial,
        );

        final queued = await adoptLocalPlannerRows(
          database,
          SyncOutboxWriter(SyncOutboxDao(database)),
          userId: _userId,
          deviceId: 'device-1',
        );
        expect(queued, 3);
        final ops = await outbox();
        expect(ops.map((o) => o.recordTableName), [
          'life_categories',
          'plan_blocks',
          'block_day_statuses',
        ]);
        expect(ops.every((o) => o.baseVersion == 0), isTrue);
        final blocks = await database.select(database.planBlocks).get();
        expect(blocks.every((b) => b.userId == _userId), isTrue);
        expect(
          blocks.firstWhere((b) => b.id == gone).syncStatus,
          SyncRecordStatuses.localOnly,
        );
        expect(
          blocks.firstWhere((b) => b.id == keep).syncStatus,
          SyncRecordStatuses.pending,
        );

        // A second run finds nothing new.
        expect(
          await adoptLocalPlannerRows(
            database,
            SyncOutboxWriter(SyncOutboxDao(database)),
            userId: _userId,
            deviceId: 'device-1',
          ),
          0,
        );
      },
    );
  });

  group('pull', () {
    final at = DateTime.utc(2026, 10, 28, 7);
    SyncPullChange change(
      String table,
      String id,
      Map<String, dynamic> fields, {
      int version = 1,
      int serverVersion = 10,
      DateTime? deletedAt,
    }) => SyncPullChange(
      tableName: table,
      remoteId: id,
      operation: deletedAt == null
          ? SyncOperationType.upsert
          : SyncOperationType.delete,
      serverVersion: serverVersion,
      version: version,
      deletedAt: deletedAt,
      payload: {
        'id': id,
        'remote_id': id,
        'user_id': _userId,
        'created_at': '2026-10-28T05:00:00+00:00',
        'updated_at': '2026-10-28T06:00:00+00:00',
        'deleted_at': deletedAt?.toIso8601String(),
        'version': version,
        'server_version': serverVersion,
        ...fields,
      },
    );

    const categoryId = 'c0000000-0000-4000-8000-000000000001';
    const blockId = 'b0000000-0000-4000-8000-000000000001';
    const statusId = 'd0000000-0000-4000-8000-000000000001';

    List<SyncPullChange> serverRows() => [
      change('block_day_statuses', statusId, {
        'block_id': blockId,
        'day': '2026-10-28',
        'status': 'partial',
        'note': null,
      }),
      change('plan_blocks', blockId, {
        'title': 'Hifz',
        'note': 'juz 30',
        'category': categoryId,
        'start_anchor': 'fajr',
        'start_minutes': 20,
        'end_anchor': 'sunrise',
        'end_minutes': 0,
        'weekdays_mask': 111,
        'on_date': null,
        'reminder_offset_minutes': null,
        'sort_order': 0,
        'is_archived': false,
      }),
      change('life_categories', categoryId, {
        'name': 'Hifz',
        'icon_key': 'book',
        'color_key': 'soft',
        'sort_order': 0,
        'is_archived': false,
      }),
    ];

    test('rows from the other phone arrive with their references', () async {
      await Phase7SyncRemoteApplier(
        database,
      ).applyChanges(serverRows(), lastSyncedAt: at);
      final category = await database
          .select(database.lifeCategories)
          .getSingle();
      final block = await database.select(database.planBlocks).getSingle();
      final status = await database
          .select(database.blockDayStatuses)
          .getSingle();
      expect(category.id, categoryId);
      expect(category.syncStatus, SyncRecordStatuses.synced);
      expect(block.id, blockId);
      expect(block.category, category.id);
      expect(block.weekdaysMask, 111);
      expect(block.note, 'juz 30');
      expect(status.blockId, block.id);
      expect(status.day, DateTime(2026, 10, 28));
      expect(status.status, 'partial');

      final rules = await repo().watchRules().first;
      expect(
        rules.single.start,
        const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: 20),
      );
    });

    test(
      'an unsent local change is kept; a server delete hides the block',
      () async {
        final applier = Phase7SyncRemoteApplier(database);
        await applier.applyChanges(serverRows(), lastSyncedAt: at);
        await (database.update(database.planBlocks)).write(
          const PlanBlocksCompanion(
            title: Value('Mine'),
            syncStatus: Value(SyncRecordStatuses.pending),
          ),
        );
        await applier.applyChanges([
          change(
            'plan_blocks',
            blockId,
            {
              'title': 'Theirs',
              'category': 'study',
              'start_anchor': 'fixed',
              'start_minutes': 1,
              'end_anchor': 'fixed',
              'end_minutes': 2,
            },
            version: 2,
            serverVersion: 11,
          ),
        ], lastSyncedAt: at);
        expect(
          (await database.select(database.planBlocks).getSingle()).title,
          'Mine',
        );

        await (database.update(database.planBlocks)).write(
          const PlanBlocksCompanion(
            syncStatus: Value(SyncRecordStatuses.synced),
          ),
        );
        await applier.applyChanges([
          change(
            'plan_blocks',
            blockId,
            const {},
            version: 3,
            serverVersion: 12,
            deletedAt: at,
          ),
        ], lastSyncedAt: at);
        final block = await database.select(database.planBlocks).getSingle();
        expect(block.deletedAt, isNotNull);
        expect(await repo().watchRules().first, isEmpty);
      },
    );

    test('bootstrap rows become the same changes', () {
      const mapper = BootstrapRestoreTableMapper();
      final row = {
        'id': blockId,
        'user_id': _userId,
        'version': 2,
        'server_version': 15,
        'deleted_at': null,
        'title': 'Hifz',
      };
      final c = mapper.plannerChange(
        'plan_blocks',
        row,
        authenticatedUserId: _userId,
      );
      expect(c.remoteId, blockId);
      expect(c.operation, SyncOperationType.upsert);
      expect(c.payload['remote_id'], blockId);
      expect(
        () => mapper.plannerChange(
          'plan_blocks',
          row,
          authenticatedUserId: 'someone-else',
        ),
        throwsArgumentError,
      );
    });
  });

  test(
    'a second status for the same block and day takes the server row',
    () async {
      final r = repo();
      const blockId = 'b0000000-0000-4000-8000-000000000009';
      const serverStatusId = 'd0000000-0000-4000-8000-000000000009';
      await database
          .into(database.planBlocks)
          .insert(
            PlanBlocksCompanion.insert(
              id: blockId,
              title: 'Math',
              category: 'study',
              startAnchor: 'fixed',
              startMinutes: 540,
              endAnchor: 'fixed',
              endMinutes: 600,
            ).copyWith(
              remoteId: const Value(blockId),
              userId: const Value(_userId),
              syncStatus: const Value(SyncRecordStatuses.synced),
            ),
          );
      await r.setStatus(blockId, DateTime(2026, 10, 28), BlockDayState.partial);
      final op = (await outbox()).single;
      final local = await database
          .select(database.blockDayStatuses)
          .getSingle();

      final status =
          await SyncConflictResolver(
            database: database,
            outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
          ).resolveConflict(
            SyncPushConflict(
              operationId: op.operationId,
              tableName: 'block_day_statuses',
              recordRemoteId: local.remoteId,
              operationType: SyncOperationType.upsert,
              baseVersion: 0,
              serverVersion: 1,
              localPayload: payloadOf(op),
              serverPayload: {
                'id': serverStatusId,
                'block_id': blockId,
                'day': '2026-10-28',
                'status': 'done',
                'created_at': '2026-10-28T05:00:00+00:00',
                'updated_at': '2026-10-28T05:30:00+00:00',
                'deleted_at': null,
                'version': 1,
              },
              resolutionHint: SyncConflictResolver.naturalKeyConflictHint,
            ),
          );

      expect(status, SyncConflictResolutionStatus.autoResolved);
      final row = await database.select(database.blockDayStatuses).getSingle();
      expect(row.id, local.id);
      expect(row.remoteId, serverStatusId);
      expect(row.status, 'done', reason: 'the other phone marked it first');
      expect(row.syncStatus, SyncRecordStatuses.synced);
    },
  );

  group('built-in routine times', () {
    const fajrStart = PlanTimePoint(anchor: PlanAnchor.fajr, minutes: 20);
    const fajrEnd = PlanTimePoint(anchor: PlanAnchor.sunrise, minutes: 0);
    const serverRowId = 'e0000000-0000-4000-8000-000000000001';

    Future<String> pinFajr(DayPlannerRepository r) => r.pinBuiltinTime(
      builtinKey: 'after_fajr',
      title: 'After Fajr',
      start: fajrStart,
      end: fajrEnd,
      repeat: const PlanRepeat(),
    );

    Map<String, dynamic> serverRow({
      String title = 'ফজরের পর',
      int startMinutes = 30,
    }) => {
      'id': serverRowId,
      'remote_id': serverRowId,
      'user_id': _userId,
      'title': title,
      'note': null,
      'category': 'ibadah',
      'start_anchor': 'fajr',
      'start_minutes': startMinutes,
      'end_anchor': 'sunrise',
      'end_minutes': 0,
      'weekdays_mask': 127,
      'on_date': null,
      'reminder_offset_minutes': null,
      'sort_order': 0,
      'is_archived': false,
      'builtin_key': 'after_fajr',
      'created_at': '2026-10-28T05:00:00+00:00',
      'updated_at': '2026-10-28T05:30:00+00:00',
      'deleted_at': null,
      'version': 1,
    };

    test('adding, removing and adding again use one row', () async {
      final r = repo();
      final id = await pinFajr(r);
      var row = await database.select(database.planBlocks).getSingle();
      expect(row.builtinKey, 'after_fajr');
      expect(row.category, 'ibadah');
      expect(await r.watchRules().first, isEmpty, reason: 'not a My Day block');
      final all = await r.watchRoutineTimeRules().first;
      expect(all.single.builtinKey, 'after_fajr');
      expect(all.single.remoteId, row.remoteId);

      await r.unpinBuiltinTime('after_fajr');
      row = await database.select(database.planBlocks).getSingle();
      expect(row.isArchived, isTrue);
      expect(row.deletedAt, isNull);
      expect(await r.watchRoutineTimeRules().first, isEmpty);

      expect(await pinFajr(r), id);
      row = await database.select(database.planBlocks).getSingle();
      expect(row.isArchived, isFalse);
      expect(row.version, 3);

      final ops = await outbox();
      expect(ops, hasLength(3));
      for (final op in ops) {
        expect(op.recordRemoteId, row.remoteId);
        expect(payloadOf(op)['builtin_key'], 'after_fajr');
        final allowed = {..._commonKeys, ..._serverKeys['plan_blocks']!};
        expect(payloadOf(op).keys.toSet().difference(allowed), isEmpty);
      }
      expect(payloadOf(ops[1])['is_archived'], isTrue);
    });

    test("the other phone's row replaces this phone's synced one", () async {
      await pinFajr(repo());
      await (database.update(database.planBlocks)).write(
        const PlanBlocksCompanion(syncStatus: Value(SyncRecordStatuses.synced)),
      );
      final local = await database.select(database.planBlocks).getSingle();

      await Phase7SyncRemoteApplier(database).applyChanges([
        SyncPullChange(
          tableName: 'plan_blocks',
          remoteId: serverRowId,
          operation: SyncOperationType.upsert,
          serverVersion: 20,
          version: 1,
          deletedAt: null,
          payload: serverRow(),
        ),
      ], lastSyncedAt: DateTime.utc(2026, 10, 28, 7));

      final row = await database.select(database.planBlocks).getSingle();
      expect(row.id, local.id);
      expect(row.remoteId, serverRowId);
      expect(row.startMinutes, 30);
      expect(row.builtinKey, 'after_fajr');
    });

    test('an unsent local change is kept until its push', () async {
      await pinFajr(repo());
      await Phase7SyncRemoteApplier(database).applyChanges([
        SyncPullChange(
          tableName: 'plan_blocks',
          remoteId: serverRowId,
          operation: SyncOperationType.upsert,
          serverVersion: 20,
          version: 1,
          deletedAt: null,
          payload: serverRow(),
        ),
      ], lastSyncedAt: DateTime.utc(2026, 10, 28, 7));
      final row = await database.select(database.planBlocks).getSingle();
      expect(row.startMinutes, 20);
      expect(row.syncStatus, SyncRecordStatuses.pending);
    });

    test(
      'a push refused for the same built-in time takes the server row',
      () async {
        await pinFajr(repo());
        final op = (await outbox()).single;
        final local = await database.select(database.planBlocks).getSingle();

        final status =
            await SyncConflictResolver(
              database: database,
              outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
            ).resolveConflict(
              SyncPushConflict(
                operationId: op.operationId,
                tableName: 'plan_blocks',
                recordRemoteId: local.remoteId,
                operationType: SyncOperationType.upsert,
                baseVersion: 0,
                serverVersion: 1,
                localPayload: payloadOf(op),
                serverPayload: serverRow(),
                resolutionHint: SyncConflictResolver.naturalKeyConflictHint,
              ),
            );

        expect(status, SyncConflictResolutionStatus.autoResolved);
        final row = await database.select(database.planBlocks).getSingle();
        expect(row.id, local.id);
        expect(row.remoteId, serverRowId);
        expect(row.startMinutes, 30, reason: 'the other phone added it first');
        expect(row.syncStatus, SyncRecordStatuses.synced);
      },
    );
  });
}
