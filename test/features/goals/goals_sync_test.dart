import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/bootstrap_restore_table_mapper.dart';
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

// The payload keys migration 0062 accepts (sync_push_planner_v1).
const _commonKeys = {
  'remote_id',
  'created_at',
  'updated_at',
  'deleted_at',
  'version',
};
const _serverKeys = {
  'goals': {
    'title',
    'note',
    'category',
    'target_date',
    'completed_at',
    'sort_order',
    'is_archived',
    'metadata_json',
  },
  'goal_milestones': {
    'goal_id',
    'title',
    'target_date',
    'done_at',
    'sort_order',
    'metadata_json',
  },
  'plan_tasks': {
    'title',
    'note',
    'goal_id',
    'milestone_id',
    'day',
    'time_key',
    'estimate_minutes',
    'category',
    'done_at',
    'sort_order',
    'metadata_json',
  },
};

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  GoalsRepository repo({String? userId = _userId}) => GoalsRepository(
    database,
    clock: () => DateTime.utc(2026, 11, 1, 6),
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

  void expectAllowedKeys(SyncOutboxData op) {
    final allowed = {..._commonKeys, ..._serverKeys[op.recordTableName]!};
    expect(
      payloadOf(op).keys.toSet().difference(allowed),
      isEmpty,
      reason: '${op.recordTableName} sends a key the server refuses',
    );
    expect(payloadOf(op)['remote_id'], op.recordRemoteId);
  }

  test('the goal tables are registered for push and pull', () {
    for (final table in GoalsSyncTables.all) {
      expect(SyncTableNames.isAllowed(table), isTrue, reason: table);
      expect(Phase6SyncTables.isAllowed(table), isTrue, reason: table);
      expect(Phase7PullTables.isAllowed(table), isTrue, reason: table);
      expect(SyncableTable.fromWireName(table).wireName, table);
    }
    expect(
      Phase7PullTables.applyPriority('goals'),
      lessThan(Phase7PullTables.applyPriority('goal_milestones')),
    );
    expect(
      Phase7PullTables.applyPriority('goal_milestones'),
      lessThan(Phase7PullTables.applyPriority('plan_tasks')),
    );
  });

  group('repository writes', () {
    test('a guest keeps everything local', () async {
      final r = repo(userId: null);
      final goalId = await r.saveGoal(
        title: 'Learn Flutter',
        milestones: const [MilestoneDraft(title: 'Dart')],
      );
      await r.saveTask(title: 'Chapter 1', goalId: goalId);
      expect(await outbox(), isEmpty);
      final goal = await database.select(database.goals).getSingle();
      final task = await database.select(database.planTasks).getSingle();
      expect(goal.syncStatus, SyncRecordStatuses.localOnly);
      expect(goal.userId, isNull);
      expect(task.syncStatus, SyncRecordStatuses.localOnly);
    });

    test('signed in: every change is queued with an allowed payload', () async {
      final r = repo();
      final goalId = await r.saveGoal(
        title: 'Learn Flutter',
        category: 'skill',
        targetDate: DateTime(2026, 12, 31),
        milestones: [
          MilestoneDraft(title: 'Dart', targetDate: DateTime(2026, 11, 15)),
        ],
      );
      final milestone = (await r.milestonesOf(goalId)).single;
      await r.saveTask(
        title: 'Chapter 1',
        goalId: goalId,
        milestoneId: milestone.id,
        day: DateTime(2026, 11, 2),
        timeKey: 'after_dhuhr',
        estimateMinutes: 45,
      );

      final ops = await outbox();
      expect(ops.map((o) => o.recordTableName), [
        'goals',
        'goal_milestones',
        'plan_tasks',
      ]);
      for (final op in ops) {
        expectAllowedKeys(op);
        expect(op.baseVersion, 0);
      }
      final goal = await database.select(database.goals).getSingle();
      expect(goal.userId, _userId);
      expect(goal.syncStatus, SyncRecordStatuses.pending);

      final goalPayload = payloadOf(ops[0]);
      expect(goalPayload['title'], 'Learn Flutter');
      expect(goalPayload['category'], 'skill');
      expect(goalPayload['target_date'], '2026-12-31');
      final milestonePayload = payloadOf(ops[1]);
      expect(milestonePayload['goal_id'], goal.remoteId);
      expect(milestonePayload['target_date'], '2026-11-15');
      final taskPayload = payloadOf(ops[2]);
      expect(taskPayload['goal_id'], goal.remoteId);
      expect(taskPayload['milestone_id'], milestone.remoteId);
      expect(taskPayload['day'], '2026-11-02');
      expect(taskPayload['time_key'], 'after_dhuhr');
      expect(taskPayload['estimate_minutes'], 45);
    });

    test('edits send the synced version; deletes are sent', () async {
      final r = repo();
      final taskId = await r.saveTask(title: 'Read');
      // As if the first upload was accepted.
      await (database.update(database.planTasks)).write(
        const PlanTasksCompanion(syncStatus: Value(SyncRecordStatuses.synced)),
      );
      await r.setTaskDone(taskId, true);
      await r.moveTaskToDay(taskId, DateTime(2026, 11, 3));
      await r.deleteTask(taskId);

      final ops = await outbox();
      expect(
        ops.map(
          (o) => '${o.recordTableName}:${o.operationType}:${o.baseVersion}',
        ),
        [
          'plan_tasks:upsert:0',
          'plan_tasks:upsert:1',
          'plan_tasks:upsert:2',
          'plan_tasks:delete:3',
        ],
      );
      expect(payloadOf(ops[1])['done_at'], isNotNull);
      expect(payloadOf(ops[2])['day'], '2026-11-03');
      expect(payloadOf(ops.last)['deleted_at'], isNotNull);
    });

    test('deleting a goal with its tasks sends every delete', () async {
      final r = repo();
      final goalId = await r.saveGoal(
        title: 'Goal',
        milestones: const [MilestoneDraft(title: 'Step')],
      );
      await r.saveTask(title: 'Task', goalId: goalId);
      // As if every first upload was accepted.
      await (database.update(database.goals)).write(
        const GoalsCompanion(syncStatus: Value(SyncRecordStatuses.synced)),
      );
      await (database.update(database.goalMilestones)).write(
        const GoalMilestonesCompanion(
          syncStatus: Value(SyncRecordStatuses.synced),
        ),
      );
      await (database.update(database.planTasks)).write(
        const PlanTasksCompanion(syncStatus: Value(SyncRecordStatuses.synced)),
      );
      await r.deleteGoal(goalId, withTasks: true);

      final deletes = [
        for (final op in await outbox())
          if (op.operationType == 'delete') op.recordTableName,
      ];
      expect(deletes, ['goals', 'goal_milestones', 'plan_tasks']);
    });

    test('a task that never left the phone is not sent as a delete', () async {
      final taskId = await repo(userId: null).saveTask(title: 'Task');
      await repo().deleteTask(taskId);
      expect(await outbox(), isEmpty);
      final task = await database.select(database.planTasks).getSingle();
      expect(task.deletedAt, isNotNull);
      expect(task.syncStatus, SyncRecordStatuses.localOnly);
    });
  });

  group('adoption', () {
    test(
      'guest rows go to the account; deleted ones are not uploaded',
      () async {
        final guest = repo(userId: null);
        final goalId = await guest.saveGoal(
          title: 'Goal',
          milestones: const [MilestoneDraft(title: 'Step')],
        );
        await guest.saveTask(title: 'Keep', goalId: goalId);
        final gone = await guest.saveTask(title: 'Gone');
        await guest.deleteTask(gone);

        final queued = await adoptLocalGoalRows(
          database,
          SyncOutboxWriter(SyncOutboxDao(database)),
          userId: _userId,
          deviceId: 'device-1',
        );
        expect(queued, 3);
        final ops = await outbox();
        expect(ops.map((o) => o.recordTableName), [
          'goals',
          'goal_milestones',
          'plan_tasks',
        ]);
        for (final op in ops) {
          expectAllowedKeys(op);
          expect(op.baseVersion, 0);
        }
        final tasks = await database.select(database.planTasks).get();
        expect(tasks.every((t) => t.userId == _userId), isTrue);
        expect(
          tasks.firstWhere((t) => t.id == gone).syncStatus,
          SyncRecordStatuses.localOnly,
        );

        // A second run finds nothing new.
        expect(
          await adoptLocalGoalRows(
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
    final at = DateTime.utc(2026, 11, 1, 7);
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
        'created_at': '2026-11-01T05:00:00+00:00',
        'updated_at': '2026-11-01T06:00:00+00:00',
        'deleted_at': deletedAt?.toIso8601String(),
        'version': version,
        'server_version': serverVersion,
        ...fields,
      },
    );

    const goalId = 'a0000000-0000-4000-8000-000000000001';
    const milestoneId = 'a1000000-0000-4000-8000-000000000001';
    const taskId = 'a2000000-0000-4000-8000-000000000001';

    // Children first: the applier must order them itself.
    List<SyncPullChange> serverRows() => [
      change('plan_tasks', taskId, {
        'title': 'Chapter 1',
        'note': null,
        'goal_id': goalId,
        'milestone_id': milestoneId,
        'day': '2026-11-02',
        'time_key': 'after_asr',
        'estimate_minutes': 30,
        'category': 'study',
        'done_at': null,
        'sort_order': 0,
      }),
      change('goal_milestones', milestoneId, {
        'goal_id': goalId,
        'title': 'Dart',
        'target_date': '2026-11-15',
        'done_at': null,
        'sort_order': 0,
      }),
      change('goals', goalId, {
        'title': 'Learn Flutter',
        'note': 'every day',
        'category': 'skill',
        'target_date': '2026-12-31',
        'completed_at': null,
        'sort_order': 0,
        'is_archived': false,
      }),
    ];

    test('rows from the other phone arrive with their references', () async {
      await Phase7SyncRemoteApplier(
        database,
      ).applyChanges(serverRows(), lastSyncedAt: at);
      final goal = await database.select(database.goals).getSingle();
      final milestone = await database
          .select(database.goalMilestones)
          .getSingle();
      final task = await database.select(database.planTasks).getSingle();
      expect(goal.id, goalId);
      expect(goal.syncStatus, SyncRecordStatuses.synced);
      expect(goal.note, 'every day');
      expect(goal.targetDate, DateTime(2026, 12, 31));
      expect(milestone.goalId, goal.id);
      expect(milestone.targetDate, DateTime(2026, 11, 15));
      expect(task.goalId, goal.id);
      expect(task.milestoneId, milestone.id);
      expect(task.day, DateTime(2026, 11, 2));
      expect(task.timeKey, 'after_asr');
      expect(task.estimateMinutes, 30);

      final tasks = await repo().watchTasks().first;
      expect(tasks.single.title, 'Chapter 1');
    });

    test(
      'an unsent local change is kept; a server delete hides the task',
      () async {
        final applier = Phase7SyncRemoteApplier(database);
        await applier.applyChanges(serverRows(), lastSyncedAt: at);
        await (database.update(database.planTasks)).write(
          const PlanTasksCompanion(
            title: Value('Mine'),
            syncStatus: Value(SyncRecordStatuses.pending),
          ),
        );
        await applier.applyChanges([
          change(
            'plan_tasks',
            taskId,
            {'title': 'Theirs'},
            version: 2,
            serverVersion: 11,
          ),
        ], lastSyncedAt: at);
        expect(
          (await database.select(database.planTasks).getSingle()).title,
          'Mine',
        );

        await (database.update(database.planTasks)).write(
          const PlanTasksCompanion(
            syncStatus: Value(SyncRecordStatuses.synced),
          ),
        );
        await applier.applyChanges([
          change(
            'plan_tasks',
            taskId,
            const {},
            version: 3,
            serverVersion: 12,
            deletedAt: at,
          ),
        ], lastSyncedAt: at);
        final task = await database.select(database.planTasks).getSingle();
        expect(task.deletedAt, isNotNull);
        expect(await repo().watchTasks().first, isEmpty);
      },
    );

    test('bootstrap rows become the same changes', () {
      const mapper = BootstrapRestoreTableMapper();
      final row = {
        'id': goalId,
        'user_id': _userId,
        'version': 2,
        'server_version': 15,
        'deleted_at': null,
        'title': 'Learn Flutter',
      };
      final c = mapper.plannerChange(
        'goals',
        row,
        authenticatedUserId: _userId,
      );
      expect(c.tableName, 'goals');
      expect(c.remoteId, goalId);
      expect(c.operation, SyncOperationType.upsert);
      expect(c.payload['remote_id'], goalId);
    });
  });
}
