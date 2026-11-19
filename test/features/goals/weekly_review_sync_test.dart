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
import 'package:islamic_amal_tracker_v2/src/features/goals/data/goals_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/data/sync/goals_sync.dart';

const _userId = '11111111-1111-4111-8111-111111111111';

// The payload keys migration 0063 accepts for weekly_reviews.
const _allowedKeys = {
  'remote_id',
  'created_at',
  'updated_at',
  'deleted_at',
  'version',
  'week_start',
  'focus_goal_ids',
  'went_well',
  'to_change',
  'completed_at',
  'dismissed_at',
  'metadata_json',
};

void main() {
  late AppDatabase database;
  final weekStart = DateTime(2026, 10, 31);

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  GoalsRepository repo({String? userId = _userId}) => GoalsRepository(
    database,
    clock: () => DateTime.utc(2026, 11, 6, 15),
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

  test('weekly_reviews is registered for push and pull', () {
    const table = GoalsSyncTables.weeklyReviews;
    expect(SyncTableNames.isAllowed(table), isTrue);
    expect(Phase6SyncTables.isAllowed(table), isTrue);
    expect(Phase7PullTables.isAllowed(table), isTrue);
    expect(SyncableTable.fromWireName(table).wireName, table);
  });

  group('repository', () {
    test('a review is saved once per week with an allowed payload', () async {
      final r = repo();
      final goalId = await r.saveGoal(title: 'Learn Flutter');
      final first = await r.saveReview(
        weekStart: DateTime(2026, 10, 31, 18),
        focusGoalIds: [goalId, goalId],
        wentWell: ' Fajr on time ',
        toChange: '  ',
      );
      final second = await r.saveReview(
        weekStart: weekStart,
        focusGoalIds: const [],
        wentWell: 'Fajr on time',
        toChange: 'Sleep earlier',
      );
      expect(second, first);

      final rows = await database.select(database.weeklyReviews).get();
      expect(rows, hasLength(1));
      final review = rows.single;
      expect(review.weekStart, weekStart);
      expect(review.toChange, 'Sleep earlier');
      expect(review.completedAt, isNotNull);
      expect(review.version, 2);
      expect(review.syncStatus, SyncRecordStatuses.pending);

      final ops = [
        for (final op in await outbox())
          if (op.recordTableName == 'weekly_reviews') op,
      ];
      expect(ops.map((o) => o.baseVersion), [0, 1]);
      for (final op in ops) {
        expect(payloadOf(op).keys.toSet().difference(_allowedKeys), isEmpty);
        expect(payloadOf(op)['week_start'], '2026-10-31');
      }
      final firstPayload = payloadOf(ops.first);
      expect(firstPayload['focus_goal_ids'], [goalId]);
      expect(firstPayload['went_well'], 'Fajr on time');
      expect(firstPayload['to_change'], isNull);
      expect(payloadOf(ops.last)['focus_goal_ids'], isEmpty);
    });

    test('"not this week" is kept apart from a finished review', () async {
      final r = repo();
      await r.dismissReviewWeek(weekStart);
      var review = (await r.reviewOfWeek(weekStart))!;
      expect(review.dismissedAt, isNotNull);
      expect(review.completedAt, isNull);

      await r.saveReview(weekStart: weekStart);
      review = (await r.reviewOfWeek(weekStart))!;
      expect(review.completedAt, isNotNull);
      expect(review.dismissedAt, isNull);
    });

    test(
      'a guest keeps reviews local; delete of a local one sends nothing',
      () async {
        final guest = repo(userId: null);
        final id = await guest.saveReview(weekStart: weekStart);
        await guest.deleteReview(id);
        expect(await outbox(), isEmpty);
        expect(await guest.watchReviews().first, isEmpty);
      },
    );

    test('leftover tasks move, lose their day or go in one go', () async {
      final r = repo(userId: null);
      final a = await r.saveTask(title: 'A', day: DateTime(2026, 11, 4));
      final b = await r.saveTask(title: 'B', day: DateTime(2026, 11, 5));
      final c = await r.saveTask(title: 'C', day: DateTime(2026, 11, 1));
      await r.rearrangeTasks(
        moves: {a: DateTime(2026, 11, 8, 13), b: null},
        drop: [c],
      );
      final tasks = {for (final t in await r.watchTasks().first) t.id: t};
      expect(tasks[a]!.day, DateTime(2026, 11, 8));
      expect(tasks[b]!.day, isNull);
      expect(tasks.containsKey(c), isFalse);
    });

    test('block statuses of the week are counted', () async {
      await database.customStatement(
        "INSERT INTO plan_blocks (id, remote_id, title, category, start_anchor, "
        "start_minutes, end_anchor, end_minutes, sync_status, created_at, "
        "updated_at) VALUES ('b', 'b', 'Study', 'study', 'fixed', 480, "
        "'fixed', 540, 'local_only', 1, 1)",
      );
      for (final (id, day, status) in [
        ('s1', '2026-10-30', 'done'),
        ('s2', '2026-10-31', 'done'),
        ('s3', '2026-11-03', 'partial'),
        ('s4', '2026-11-07', 'skipped'),
      ]) {
        await database.customStatement(
          "INSERT INTO block_day_statuses (id, remote_id, block_id, day, "
          "status, sync_status, created_at, updated_at) VALUES ('$id', '$id', "
          "'b', '$day', '$status', 'local_only', 1, 1)",
        );
      }
      expect(
        await repo().blockStatusesBetween(weekStart, DateTime(2026, 11, 6)),
        unorderedEquals(['done', 'partial']),
      );
    });
  });

  test('guest reviews are adopted on sign-in', () async {
    await repo(userId: null).saveReview(weekStart: weekStart);
    final queued = await adoptLocalGoalRows(
      database,
      SyncOutboxWriter(SyncOutboxDao(database)),
      userId: _userId,
      deviceId: 'device-1',
    );
    expect(queued, 1);
    final op = (await outbox()).single;
    expect(op.recordTableName, 'weekly_reviews');
    expect(op.baseVersion, 0);
    expect(payloadOf(op).keys.toSet().difference(_allowedKeys), isEmpty);
  });

  group('pull', () {
    const serverId = 'f0000000-0000-4000-8000-000000000001';
    SyncPullChange change({int version = 1, DateTime? deletedAt}) =>
        SyncPullChange(
          tableName: 'weekly_reviews',
          remoteId: serverId,
          operation: deletedAt == null
              ? SyncOperationType.upsert
              : SyncOperationType.delete,
          serverVersion: 10 + version,
          version: version,
          deletedAt: deletedAt,
          payload: {
            'id': serverId,
            'remote_id': serverId,
            'user_id': _userId,
            'week_start': '2026-10-31',
            'focus_goal_ids': ['a0000000-0000-4000-8000-000000000001'],
            'went_well': 'From the other phone',
            'to_change': null,
            'completed_at': '2026-11-06T16:00:00+00:00',
            'dismissed_at': null,
            'created_at': '2026-11-06T16:00:00+00:00',
            'updated_at': '2026-11-06T16:00:00+00:00',
            'deleted_at': deletedAt?.toIso8601String(),
            'version': version,
          },
        );
    final at = DateTime.utc(2026, 11, 6, 17);

    test("the other phone's review arrives", () async {
      await Phase7SyncRemoteApplier(
        database,
      ).applyChanges([change()], lastSyncedAt: at);
      final review = await database.select(database.weeklyReviews).getSingle();
      expect(review.id, serverId);
      expect(review.weekStart, weekStart);
      expect(review.wentWell, 'From the other phone');
      expect(GoalsSyncMapper.focusIds(review.focusGoalIds), [
        'a0000000-0000-4000-8000-000000000001',
      ]);
      expect(review.syncStatus, SyncRecordStatuses.synced);

      await Phase7SyncRemoteApplier(
        database,
      ).applyChanges([change(version: 2, deletedAt: at)], lastSyncedAt: at);
      expect(await repo().watchReviews().first, isEmpty);
    });

    test('a synced review of the same week takes the server row', () async {
      await repo().saveReview(weekStart: weekStart, wentWell: 'Mine');
      await (database.update(database.weeklyReviews)).write(
        const WeeklyReviewsCompanion(
          syncStatus: Value(SyncRecordStatuses.synced),
        ),
      );
      final local = await database.select(database.weeklyReviews).getSingle();
      await Phase7SyncRemoteApplier(
        database,
      ).applyChanges([change()], lastSyncedAt: at);
      final rows = await database.select(database.weeklyReviews).get();
      expect(rows, hasLength(1));
      expect(rows.single.id, local.id);
      expect(rows.single.remoteId, serverId);
      expect(rows.single.wentWell, 'From the other phone');
    });

    test('an unsent review of the same week is kept until its push', () async {
      await repo().saveReview(weekStart: weekStart, wentWell: 'Mine');
      await Phase7SyncRemoteApplier(
        database,
      ).applyChanges([change()], lastSyncedAt: at);
      final rows = await database.select(database.weeklyReviews).get();
      expect(rows, hasLength(1));
      expect(rows.single.wentWell, 'Mine');
    });

    test('a push refused for the same week takes the server row', () async {
      await repo().saveReview(weekStart: weekStart, wentWell: 'Mine');
      final op = (await outbox()).single;
      final local = await database.select(database.weeklyReviews).getSingle();

      final status =
          await SyncConflictResolver(
            database: database,
            outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
          ).resolveConflict(
            SyncPushConflict(
              operationId: op.operationId,
              tableName: 'weekly_reviews',
              recordRemoteId: local.remoteId,
              operationType: SyncOperationType.upsert,
              baseVersion: 0,
              serverVersion: 1,
              localPayload: payloadOf(op),
              serverPayload: change().payload,
              resolutionHint: SyncConflictResolver.naturalKeyConflictHint,
            ),
          );

      expect(status, SyncConflictResolutionStatus.autoResolved);
      final row = await database.select(database.weeklyReviews).getSingle();
      expect(row.id, local.id);
      expect(row.remoteId, serverId);
      expect(row.syncStatus, SyncRecordStatuses.synced);
    });

    test('bootstrap rows become the same changes', () {
      const mapper = BootstrapRestoreTableMapper();
      final c = mapper.plannerChange('weekly_reviews', {
        'id': serverId,
        'user_id': _userId,
        'version': 1,
        'server_version': 11,
        'deleted_at': null,
        'week_start': '2026-10-31',
      }, authenticatedUserId: _userId);
      expect(c.tableName, 'weekly_reviews');
      expect(c.payload['remote_id'], serverId);
    });
  });
}
