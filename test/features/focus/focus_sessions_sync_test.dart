import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/phase6_sync_tables.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/phase7_pull_tables.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/data/goals_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/data/sync/goals_sync.dart';

const _userId = '11111111-1111-4111-8111-111111111111';

// The payload keys migration 0064 accepts for focus_sessions.
const _allowedKeys = {
  'remote_id',
  'created_at',
  'updated_at',
  'deleted_at',
  'version',
  'day',
  'mode',
  'source',
  'started_at',
  'ended_at',
  'planned_minutes',
  'focus_seconds',
  'category',
  'goal_id',
  'task_id',
  'time_key',
  'note',
  'interruptions',
  'metadata_json',
};

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  GoalsRepository repo({String? userId = _userId}) => GoalsRepository(
    database,
    clock: () => DateTime.utc(2026, 11, 2, 6),
    deviceIdService: SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    ),
    currentUserIdReader: () async => userId,
  );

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

  test('focus_sessions is registered for push and pull', () {
    const table = GoalsSyncTables.focusSessions;
    expect(SyncTableNames.isAllowed(table), isTrue);
    expect(Phase6SyncTables.isAllowed(table), isTrue);
    expect(Phase7PullTables.isAllowed(table), isTrue);
    expect(SyncableTable.fromWireName(table).wireName, table);
  });

  test('a timer session is queued with an allowed payload', () async {
    final r = repo();
    final goalId = await r.saveGoal(title: 'Learn Flutter');
    final taskId = await r.saveTask(title: 'Chapter 1', goalId: goalId);
    await r.saveSession(
      day: DateTime(2026, 11, 2, 9),
      mode: 'pomodoro',
      source: 'timer',
      startedAt: DateTime.utc(2026, 11, 2, 4),
      endedAt: DateTime.utc(2026, 11, 2, 5),
      plannedMinutes: 50,
      focusSeconds: 3000,
      category: 'study',
      goalId: goalId,
      taskId: taskId,
      timeKey: 'after_fajr',
      interruptions: 2,
    );
    final op = (await outbox()).lastWhere(
      (o) => o.recordTableName == 'focus_sessions',
    );
    final payload = payloadOf(op);
    expect(payload.keys.toSet().difference(_allowedKeys), isEmpty);
    expect(payload['day'], '2026-11-02');
    expect(payload['mode'], 'pomodoro');
    expect(payload['focus_seconds'], 3000);
    expect(payload['goal_id'], goalId);
    expect(payload['task_id'], taskId);
    expect(payload['time_key'], 'after_fajr');
    expect(payload['interruptions'], 2);
    expect(payload['started_at'], '2026-11-02T04:00:00.000Z');
    final row = await database.select(database.focusSessions).getSingle();
    expect(row.syncStatus, SyncRecordStatuses.pending);
    expect(row.userId, _userId);
  });

  test('written time is changed and removed; seconds stay in range', () async {
    final r = repo();
    final id = await r.saveSession(
      day: DateTime(2026, 11, 1),
      mode: 'manual',
      source: 'manual',
      focusSeconds: 7200,
      note: ' Read ',
    );
    await r.saveSession(
      id: id,
      day: DateTime(2026, 11, 1),
      mode: 'manual',
      source: 'manual',
      focusSeconds: 999999,
      note: '',
    );
    var row = await database.select(database.focusSessions).getSingle();
    expect(row.focusSeconds, 86400);
    expect(row.note, isNull);
    expect(row.version, 2);
    await r.deleteSession(id);
    expect(await r.watchSessions().first, isEmpty);
    final ops = (await outbox()).map((o) => o.operationType).toList();
    expect(ops, ['upsert', 'upsert', 'delete']);
  });

  test('a guest keeps sessions local and they are adopted later', () async {
    await repo(userId: null).saveSession(
      day: DateTime(2026, 11, 2),
      mode: 'stopwatch',
      source: 'timer',
      focusSeconds: 600,
    );
    expect(await outbox(), isEmpty);
    final queued = await adoptLocalGoalRows(
      database,
      SyncOutboxWriter(SyncOutboxDao(database)),
      userId: _userId,
      deviceId: 'device-1',
    );
    expect(queued, 1);
    final op = (await outbox()).single;
    expect(op.recordTableName, 'focus_sessions');
    expect(payloadOf(op).keys.toSet().difference(_allowedKeys), isEmpty);
  });

  test("the other phone's session arrives; a delete hides it", () async {
    const id = 'e1000000-0000-4000-8000-000000000001';
    SyncPullChange change({int version = 1, DateTime? deletedAt}) =>
        SyncPullChange(
          tableName: 'focus_sessions',
          remoteId: id,
          operation: deletedAt == null
              ? SyncOperationType.upsert
              : SyncOperationType.delete,
          serverVersion: 20 + version,
          version: version,
          deletedAt: deletedAt,
          payload: {
            'id': id,
            'remote_id': id,
            'user_id': _userId,
            'day': '2026-11-02',
            'mode': 'countdown',
            'source': 'timer',
            'started_at': '2026-11-02T04:00:00+00:00',
            'ended_at': '2026-11-02T04:45:00+00:00',
            'planned_minutes': 45,
            'focus_seconds': 2700,
            'category': 'study',
            'goal_id': null,
            'task_id': null,
            'time_key': 'after_asr',
            'note': null,
            'interruptions': 0,
            'created_at': '2026-11-02T04:45:00+00:00',
            'updated_at': '2026-11-02T04:45:00+00:00',
            'deleted_at': deletedAt?.toIso8601String(),
            'version': version,
          },
        );
    final at = DateTime.utc(2026, 11, 2, 7);
    await Phase7SyncRemoteApplier(
      database,
    ).applyChanges([change()], lastSyncedAt: at);
    final row = await database.select(database.focusSessions).getSingle();
    expect(row.id, id);
    expect(row.day, DateTime(2026, 11, 2));
    expect(row.focusSeconds, 2700);
    expect(row.plannedMinutes, 45);
    expect(row.timeKey, 'after_asr');
    expect(row.syncStatus, SyncRecordStatuses.synced);

    await Phase7SyncRemoteApplier(
      database,
    ).applyChanges([change(version: 2, deletedAt: at)], lastSyncedAt: at);
    expect(await repo().watchSessions().first, isEmpty);
  });

  test('an unsent local change is kept until its push', () async {
    final id = await repo().saveSession(
      day: DateTime(2026, 11, 2),
      mode: 'manual',
      source: 'manual',
      focusSeconds: 1800,
    );
    final local = await database.select(database.focusSessions).getSingle();
    await Phase7SyncRemoteApplier(database).applyChanges([
      SyncPullChange(
        tableName: 'focus_sessions',
        remoteId: local.remoteId,
        operation: SyncOperationType.upsert,
        serverVersion: 30,
        version: 2,
        deletedAt: null,
        payload: {
          'id': local.remoteId,
          'remote_id': local.remoteId,
          'user_id': _userId,
          'day': '2026-11-02',
          'mode': 'manual',
          'source': 'manual',
          'focus_seconds': 60,
        },
      ),
    ], lastSyncedAt: DateTime.utc(2026, 11, 2, 7));
    final row = await database.select(database.focusSessions).getSingle();
    expect(row.id, id);
    expect(row.focusSeconds, 1800);
    await (database.update(database.focusSessions)).write(
      const FocusSessionsCompanion(
        syncStatus: Value(SyncRecordStatuses.synced),
      ),
    );
  });
}
