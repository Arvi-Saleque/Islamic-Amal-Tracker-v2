import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/sync/sync_outbox_writer.dart';
import '../../../day_planner/data/sync/planner_sync.dart';

/// Wire names of the goal tables (same as `SyncTableNames`).
abstract final class GoalsSyncTables {
  static const goals = 'goals';
  static const goalMilestones = 'goal_milestones';
  static const planTasks = 'plan_tasks';
  static const weeklyReviews = 'weekly_reviews';
  static const focusSessions = 'focus_sessions';

  static const all = {
    goals,
    goalMilestones,
    planTasks,
    weeklyReviews,
    focusSessions,
  };
}

/// Payloads for the goal tables (migration 0062 allowlists exactly these
/// keys). On the wire a goal or milestone reference is its remote id and a
/// user category is its remote id (built-in keys stay as they are). New
/// rows get id == remoteId, so they are the same in practice;
/// [GoalsSyncRefs] maps them anyway.
abstract final class GoalsSyncMapper {
  static String? _day(DateTime? value) {
    if (value == null) return null;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year.toString().padLeft(4, '0')}-${two(value.month)}-'
        '${two(value.day)}';
  }

  static String? _time(DateTime? value) => value?.toUtc().toIso8601String();

  static Map<String, dynamic> _common({
    required String remoteId,
    required DateTime createdAt,
    required DateTime updatedAt,
    required DateTime? deletedAt,
    required int version,
  }) => {
    'remote_id': remoteId,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'deleted_at': _time(deletedAt),
    'version': version,
  };

  static Map<String, dynamic> goalPayload(
    Goal row, {
    required String? category,
  }) => {
    ..._common(
      remoteId: row.remoteId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      version: row.version,
    ),
    'title': row.title,
    'note': row.note,
    'category': category,
    'target_date': _day(row.targetDate),
    'completed_at': _time(row.completedAt),
    'sort_order': row.sortOrder,
    'is_archived': row.isArchived,
  };

  static Map<String, dynamic> milestonePayload(
    GoalMilestone row, {
    required String goalRemoteId,
  }) => {
    ..._common(
      remoteId: row.remoteId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      version: row.version,
    ),
    'goal_id': goalRemoteId,
    'title': row.title,
    'target_date': _day(row.targetDate),
    'done_at': _time(row.doneAt),
    'sort_order': row.sortOrder,
  };

  static Map<String, dynamic> taskPayload(
    PlanTask row, {
    required String? goalRemoteId,
    required String? milestoneRemoteId,
    required String? category,
  }) => {
    ..._common(
      remoteId: row.remoteId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      version: row.version,
    ),
    'title': row.title,
    'note': row.note,
    'goal_id': goalRemoteId,
    'milestone_id': milestoneRemoteId,
    'day': _day(row.day),
    'time_key': row.timeKey,
    'estimate_minutes': row.estimateMinutes,
    'category': category,
    'done_at': _time(row.doneAt),
    'sort_order': row.sortOrder,
  };

  /// The focus goals of a review, stored as a JSON list of goal remote ids.
  static List<String> focusIds(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      return [
        for (final id in json)
          if (id is String && id.isNotEmpty) id,
      ];
    } catch (_) {
      return const [];
    }
  }

  static String encodeFocusIds(Iterable<String> ids) =>
      jsonEncode(ids.toSet().toList());

  /// Migration 0063 allowlist.
  static Map<String, dynamic> reviewPayload(WeeklyReview row) => {
    ..._common(
      remoteId: row.remoteId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      version: row.version,
    ),
    'week_start': _day(row.weekStart),
    'focus_goal_ids': focusIds(row.focusGoalIds),
    'went_well': row.wentWell,
    'to_change': row.toChange,
    'completed_at': _time(row.completedAt),
    'dismissed_at': _time(row.dismissedAt),
  };

  /// Migration 0064 allowlist.
  static Map<String, dynamic> sessionPayload(
    FocusSession row, {
    required String? goalRemoteId,
    required String? taskRemoteId,
    required String? category,
  }) => {
    ..._common(
      remoteId: row.remoteId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      version: row.version,
    ),
    'day': _day(row.day),
    'mode': row.mode,
    'source': row.source,
    'started_at': _time(row.startedAt),
    'ended_at': _time(row.endedAt),
    'planned_minutes': row.plannedMinutes,
    'focus_seconds': row.focusSeconds,
    'category': category,
    'goal_id': goalRemoteId,
    'task_id': taskRemoteId,
    'time_key': row.timeKey,
    'note': row.note,
    'interruptions': row.interruptions,
  };
}

/// Maps goal references between local ids and remote ids.
class GoalsSyncRefs {
  GoalsSyncRefs(this._db) : _planner = PlannerSyncRefs(_db);

  final AppDatabase _db;
  final PlannerSyncRefs _planner;

  Future<String?> remoteCategory(String? category) async =>
      category == null ? null : _planner.remoteCategory(category);

  Future<String?> localCategory(String? category) async =>
      category == null ? null : _planner.localCategory(category);

  Future<String> remoteGoalId(String goalId) async {
    final row = await (_db.select(
      _db.goals,
    )..where((g) => g.id.equals(goalId))).getSingleOrNull();
    return row?.remoteId ?? goalId;
  }

  Future<String> localGoalId(String goalRemoteId) async {
    final row = await (_db.select(
      _db.goals,
    )..where((g) => g.remoteId.equals(goalRemoteId))).getSingleOrNull();
    return row?.id ?? goalRemoteId;
  }

  Future<String> remoteMilestoneId(String milestoneId) async {
    final row = await (_db.select(
      _db.goalMilestones,
    )..where((m) => m.id.equals(milestoneId))).getSingleOrNull();
    return row?.remoteId ?? milestoneId;
  }

  Future<String> localMilestoneId(String milestoneRemoteId) async {
    final row =
        await (_db.select(_db.goalMilestones)
              ..where((m) => m.remoteId.equals(milestoneRemoteId)))
            .getSingleOrNull();
    return row?.id ?? milestoneRemoteId;
  }

  Future<Map<String, dynamic>> goalPayload(Goal row) async =>
      GoalsSyncMapper.goalPayload(
        row,
        category: await remoteCategory(row.category),
      );

  Future<Map<String, dynamic>> milestonePayload(GoalMilestone row) async =>
      GoalsSyncMapper.milestonePayload(
        row,
        goalRemoteId: await remoteGoalId(row.goalId),
      );

  Future<Map<String, dynamic>> taskPayload(PlanTask row) async =>
      GoalsSyncMapper.taskPayload(
        row,
        goalRemoteId: row.goalId == null
            ? null
            : await remoteGoalId(row.goalId!),
        milestoneRemoteId: row.milestoneId == null
            ? null
            : await remoteMilestoneId(row.milestoneId!),
        category: await remoteCategory(row.category),
      );

  /// Focus goals are stored as remote ids already.
  Future<Map<String, dynamic>> reviewPayload(WeeklyReview row) async =>
      GoalsSyncMapper.reviewPayload(row);

  Future<String> remoteTaskId(String taskId) async {
    final row = await (_db.select(
      _db.planTasks,
    )..where((t) => t.id.equals(taskId))).getSingleOrNull();
    return row?.remoteId ?? taskId;
  }

  Future<String> localTaskId(String taskRemoteId) async {
    final row = await (_db.select(
      _db.planTasks,
    )..where((t) => t.remoteId.equals(taskRemoteId))).getSingleOrNull();
    return row?.id ?? taskRemoteId;
  }

  Future<Map<String, dynamic>> sessionPayload(FocusSession row) async =>
      GoalsSyncMapper.sessionPayload(
        row,
        goalRemoteId: row.goalId == null
            ? null
            : await remoteGoalId(row.goalId!),
        taskRemoteId: row.taskId == null
            ? null
            : await remoteTaskId(row.taskId!),
        category: await remoteCategory(row.category),
      );
}

/// Writes server rows of the goal tables into the local database. Like the
/// planner, a `local_only` goal row is the user's own data, so callers only
/// overwrite synced rows ([localSyncStatus]).
class GoalsRemoteWriter {
  GoalsRemoteWriter(this._db) : _refs = GoalsSyncRefs(_db);

  final AppDatabase _db;
  final GoalsSyncRefs _refs;

  /// The local row of a review for the same week, when no row has
  /// [remoteId] (made on this phone before the other phone's arrived).
  Future<WeeklyReview?> _reviewOf(
    String remoteId,
    Map<String, dynamic>? payload,
  ) async {
    final byId = await (_db.select(
      _db.weeklyReviews,
    )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull();
    if (byId != null || payload == null) return byId;
    final week = PlannerSyncMapper.calendarDay(payload, 'week_start');
    if (week == null) return null;
    return (_db.select(_db.weeklyReviews)
          ..where((r) => r.weekStart.equalsValue(week) & r.deletedAt.isNull())
          ..limit(1))
        .getSingleOrNull();
  }

  /// [payload] lets a review be found by its week too.
  Future<String?> localSyncStatus(
    String tableName,
    String remoteId, {
    Map<String, dynamic>? payload,
  }) async {
    switch (tableName) {
      case GoalsSyncTables.goals:
        return (await (_db.select(
              _db.goals,
            )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull())
            ?.syncStatus;
      case GoalsSyncTables.goalMilestones:
        return (await (_db.select(
              _db.goalMilestones,
            )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull())
            ?.syncStatus;
      case GoalsSyncTables.planTasks:
        return (await (_db.select(
              _db.planTasks,
            )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull())
            ?.syncStatus;
      case GoalsSyncTables.weeklyReviews:
        return (await _reviewOf(remoteId, payload))?.syncStatus;
      case GoalsSyncTables.focusSessions:
        return (await (_db.select(
              _db.focusSessions,
            )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull())
            ?.syncStatus;
      default:
        throw ArgumentError.value(tableName, 'tableName');
    }
  }

  /// Inserts or overwrites the local row with the server's values.
  Future<void> write(
    String tableName,
    Map<String, dynamic> payload, {
    required String remoteId,
    required int version,
    required DateTime lastSyncedAt,
  }) async {
    final p = payload;
    final createdAt =
        PlannerSyncMapper.timestamp(p, 'created_at') ?? DateTime.now().toUtc();
    final updatedAt =
        PlannerSyncMapper.timestamp(p, 'updated_at') ?? DateTime.now().toUtc();
    final deletedAt = PlannerSyncMapper.timestamp(p, 'deleted_at');
    final userId = PlannerSyncMapper.string(p, 'user_id');
    final sourceDeviceId = PlannerSyncMapper.string(p, 'source_device_id');
    Value<String?> userValue() =>
        userId == null ? const Value.absent() : Value(userId);

    switch (tableName) {
      case GoalsSyncTables.goals:
        final existing = await (_db.select(
          _db.goals,
        )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull();
        await _db
            .into(_db.goals)
            .insertOnConflictUpdate(
              GoalsCompanion(
                id: Value(existing?.id ?? remoteId),
                remoteId: Value(remoteId),
                userId: userValue(),
                title: Value(
                  PlannerSyncMapper.string(p, 'title') ?? existing?.title ?? '',
                ),
                note: Value(PlannerSyncMapper.string(p, 'note')),
                category: Value(
                  await _refs.localCategory(
                    PlannerSyncMapper.string(p, 'category'),
                  ),
                ),
                targetDate: Value(
                  PlannerSyncMapper.calendarDay(p, 'target_date'),
                ),
                completedAt: Value(
                  PlannerSyncMapper.timestamp(p, 'completed_at'),
                ),
                sortOrder: Value(
                  PlannerSyncMapper.integer(p, 'sort_order') ?? 0,
                ),
                isArchived: Value(
                  PlannerSyncMapper.boolean(p, 'is_archived') ?? false,
                ),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(createdAt),
                updatedAt: Value(updatedAt),
                deletedAt: Value(deletedAt),
                version: Value(version),
                lastSyncedAt: Value(lastSyncedAt),
                sourceDeviceId: Value(sourceDeviceId),
              ),
            );
      case GoalsSyncTables.goalMilestones:
        final existing = await (_db.select(
          _db.goalMilestones,
        )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull();
        final goalRemote = PlannerSyncMapper.string(p, 'goal_id');
        if (goalRemote == null && existing == null) {
          throw FormatException('goal_milestones needs goal_id.', p);
        }
        await _db
            .into(_db.goalMilestones)
            .insertOnConflictUpdate(
              GoalMilestonesCompanion(
                id: Value(existing?.id ?? remoteId),
                remoteId: Value(remoteId),
                userId: userValue(),
                goalId: Value(
                  goalRemote == null
                      ? existing!.goalId
                      : await _refs.localGoalId(goalRemote),
                ),
                title: Value(
                  PlannerSyncMapper.string(p, 'title') ?? existing?.title ?? '',
                ),
                targetDate: Value(
                  PlannerSyncMapper.calendarDay(p, 'target_date'),
                ),
                doneAt: Value(PlannerSyncMapper.timestamp(p, 'done_at')),
                sortOrder: Value(
                  PlannerSyncMapper.integer(p, 'sort_order') ?? 0,
                ),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(createdAt),
                updatedAt: Value(updatedAt),
                deletedAt: Value(deletedAt),
                version: Value(version),
                lastSyncedAt: Value(lastSyncedAt),
                sourceDeviceId: Value(sourceDeviceId),
              ),
            );
      case GoalsSyncTables.planTasks:
        final existing = await (_db.select(
          _db.planTasks,
        )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull();
        final goalRemote = PlannerSyncMapper.string(p, 'goal_id');
        final milestoneRemote = PlannerSyncMapper.string(p, 'milestone_id');
        await _db
            .into(_db.planTasks)
            .insertOnConflictUpdate(
              PlanTasksCompanion(
                id: Value(existing?.id ?? remoteId),
                remoteId: Value(remoteId),
                userId: userValue(),
                title: Value(
                  PlannerSyncMapper.string(p, 'title') ?? existing?.title ?? '',
                ),
                note: Value(PlannerSyncMapper.string(p, 'note')),
                goalId: Value(
                  goalRemote == null
                      ? null
                      : await _refs.localGoalId(goalRemote),
                ),
                milestoneId: Value(
                  milestoneRemote == null
                      ? null
                      : await _refs.localMilestoneId(milestoneRemote),
                ),
                day: Value(PlannerSyncMapper.calendarDay(p, 'day')),
                timeKey: Value(PlannerSyncMapper.string(p, 'time_key')),
                estimateMinutes: Value(
                  PlannerSyncMapper.integer(p, 'estimate_minutes'),
                ),
                category: Value(
                  await _refs.localCategory(
                    PlannerSyncMapper.string(p, 'category'),
                  ),
                ),
                doneAt: Value(PlannerSyncMapper.timestamp(p, 'done_at')),
                sortOrder: Value(
                  PlannerSyncMapper.integer(p, 'sort_order') ?? 0,
                ),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(createdAt),
                updatedAt: Value(updatedAt),
                deletedAt: Value(deletedAt),
                version: Value(version),
                lastSyncedAt: Value(lastSyncedAt),
                sourceDeviceId: Value(sourceDeviceId),
              ),
            );
      case GoalsSyncTables.weeklyReviews:
        // A synced review of the same week under another id (both phones
        // made one) takes the server's id: one review per week.
        final existing = await _reviewOf(remoteId, p);
        final week =
            PlannerSyncMapper.calendarDay(p, 'week_start') ??
            existing?.weekStart;
        if (week == null) {
          throw FormatException('weekly_reviews needs week_start.', p);
        }
        final focus = p['focus_goal_ids'];
        await _db
            .into(_db.weeklyReviews)
            .insertOnConflictUpdate(
              WeeklyReviewsCompanion(
                id: Value(existing?.id ?? remoteId),
                remoteId: Value(remoteId),
                userId: userValue(),
                weekStart: Value(week),
                focusGoalIds: Value(
                  GoalsSyncMapper.encodeFocusIds([
                    if (focus is List)
                      for (final id in focus)
                        if (id is String && id.isNotEmpty) id,
                  ]),
                ),
                wentWell: Value(PlannerSyncMapper.string(p, 'went_well')),
                toChange: Value(PlannerSyncMapper.string(p, 'to_change')),
                completedAt: Value(
                  PlannerSyncMapper.timestamp(p, 'completed_at'),
                ),
                dismissedAt: Value(
                  PlannerSyncMapper.timestamp(p, 'dismissed_at'),
                ),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(createdAt),
                updatedAt: Value(updatedAt),
                deletedAt: Value(deletedAt),
                version: Value(version),
                lastSyncedAt: Value(lastSyncedAt),
                sourceDeviceId: Value(sourceDeviceId),
              ),
            );
      case GoalsSyncTables.focusSessions:
        final existing = await (_db.select(
          _db.focusSessions,
        )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull();
        final day =
            PlannerSyncMapper.calendarDay(p, 'day') ?? existing?.day;
        if (day == null) {
          throw FormatException('focus_sessions needs day.', p);
        }
        final goalRemote = PlannerSyncMapper.string(p, 'goal_id');
        final taskRemote = PlannerSyncMapper.string(p, 'task_id');
        await _db
            .into(_db.focusSessions)
            .insertOnConflictUpdate(
              FocusSessionsCompanion(
                id: Value(existing?.id ?? remoteId),
                remoteId: Value(remoteId),
                userId: userValue(),
                day: Value(day),
                mode: Value(
                  PlannerSyncMapper.string(p, 'mode') ??
                      existing?.mode ??
                      'manual',
                ),
                source: Value(
                  PlannerSyncMapper.string(p, 'source') ??
                      existing?.source ??
                      'manual',
                ),
                startedAt: Value(PlannerSyncMapper.timestamp(p, 'started_at')),
                endedAt: Value(PlannerSyncMapper.timestamp(p, 'ended_at')),
                plannedMinutes: Value(
                  PlannerSyncMapper.integer(p, 'planned_minutes'),
                ),
                focusSeconds: Value(
                  PlannerSyncMapper.integer(p, 'focus_seconds') ??
                      existing?.focusSeconds ??
                      0,
                ),
                category: Value(
                  await _refs.localCategory(
                    PlannerSyncMapper.string(p, 'category'),
                  ),
                ),
                goalId: Value(
                  goalRemote == null
                      ? null
                      : await _refs.localGoalId(goalRemote),
                ),
                taskId: Value(
                  taskRemote == null
                      ? null
                      : await _refs.localTaskId(taskRemote),
                ),
                timeKey: Value(PlannerSyncMapper.string(p, 'time_key')),
                note: Value(PlannerSyncMapper.string(p, 'note')),
                interruptions: Value(
                  PlannerSyncMapper.integer(p, 'interruptions') ?? 0,
                ),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(createdAt),
                updatedAt: Value(updatedAt),
                deletedAt: Value(deletedAt),
                version: Value(version),
                lastSyncedAt: Value(lastSyncedAt),
                sourceDeviceId: Value(sourceDeviceId),
              ),
            );
      default:
        throw ArgumentError.value(tableName, 'tableName');
    }
  }

  /// A server delete: the local row is marked deleted.
  Future<void> markDeleted(
    String tableName,
    String remoteId, {
    required DateTime deletedAt,
    required int version,
    required DateTime lastSyncedAt,
  }) async {
    switch (tableName) {
      case GoalsSyncTables.goals:
        await (_db.update(
          _db.goals,
        )..where((r) => r.remoteId.equals(remoteId))).write(
          GoalsCompanion(
            deletedAt: Value(deletedAt),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(version),
            lastSyncedAt: Value(lastSyncedAt),
          ),
        );
      case GoalsSyncTables.goalMilestones:
        await (_db.update(
          _db.goalMilestones,
        )..where((r) => r.remoteId.equals(remoteId))).write(
          GoalMilestonesCompanion(
            deletedAt: Value(deletedAt),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(version),
            lastSyncedAt: Value(lastSyncedAt),
          ),
        );
      case GoalsSyncTables.planTasks:
        await (_db.update(
          _db.planTasks,
        )..where((r) => r.remoteId.equals(remoteId))).write(
          PlanTasksCompanion(
            deletedAt: Value(deletedAt),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(version),
            lastSyncedAt: Value(lastSyncedAt),
          ),
        );
      case GoalsSyncTables.weeklyReviews:
        await (_db.update(
          _db.weeklyReviews,
        )..where((r) => r.remoteId.equals(remoteId))).write(
          WeeklyReviewsCompanion(
            deletedAt: Value(deletedAt),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(version),
            lastSyncedAt: Value(lastSyncedAt),
          ),
        );
      case GoalsSyncTables.focusSessions:
        await (_db.update(
          _db.focusSessions,
        )..where((r) => r.remoteId.equals(remoteId))).write(
          FocusSessionsCompanion(
            deletedAt: Value(deletedAt),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(version),
            lastSyncedAt: Value(lastSyncedAt),
          ),
        );
      default:
        throw ArgumentError.value(tableName, 'tableName');
    }
  }
}

/// Gives the goal rows that never reached the cloud (made as a guest, or by
/// the 2a build before goals synced) to [userId] and queues their upload,
/// goals first, then milestones, tasks and weekly reviews. Deleted rows that never
/// reached the cloud are only attached, not uploaded. Returns how many rows
/// were queued.
Future<int> adoptLocalGoalRows(
  AppDatabase db,
  SyncOutboxWriter outbox, {
  required String userId,
  required String? deviceId,
}) async {
  final refs = GoalsSyncRefs(db);
  var queued = 0;
  const pending = SyncRecordStatuses.pending;

  final goals =
      await (db.select(db.goals)..where(
            (r) =>
                r.userId.isNull() |
                r.syncStatus.equals(SyncRecordStatuses.localOnly),
          ))
          .get();
  for (final row in goals) {
    final upload = row.deletedAt == null;
    final updated = row.copyWith(
      userId: Value(userId),
      syncStatus: upload ? pending : row.syncStatus,
      sourceDeviceId: Value(deviceId),
    );
    await db.into(db.goals).insertOnConflictUpdate(updated.toCompanion(false));
    if (!upload) continue;
    await outbox.enqueueOrReplacePendingUpsert(
      tableName: GoalsSyncTables.goals,
      recordRemoteId: updated.remoteId,
      payloadJson: await refs.goalPayload(updated),
      baseVersion: 0,
    );
    queued++;
  }

  final milestones =
      await (db.select(db.goalMilestones)..where(
            (r) =>
                r.userId.isNull() |
                r.syncStatus.equals(SyncRecordStatuses.localOnly),
          ))
          .get();
  for (final row in milestones) {
    final upload = row.deletedAt == null;
    final updated = row.copyWith(
      userId: Value(userId),
      syncStatus: upload ? pending : row.syncStatus,
      sourceDeviceId: Value(deviceId),
    );
    await db
        .into(db.goalMilestones)
        .insertOnConflictUpdate(updated.toCompanion(false));
    if (!upload) continue;
    await outbox.enqueueOrReplacePendingUpsert(
      tableName: GoalsSyncTables.goalMilestones,
      recordRemoteId: updated.remoteId,
      payloadJson: await refs.milestonePayload(updated),
      baseVersion: 0,
    );
    queued++;
  }

  final tasks =
      await (db.select(db.planTasks)..where(
            (r) =>
                r.userId.isNull() |
                r.syncStatus.equals(SyncRecordStatuses.localOnly),
          ))
          .get();
  for (final row in tasks) {
    final upload = row.deletedAt == null;
    final updated = row.copyWith(
      userId: Value(userId),
      syncStatus: upload ? pending : row.syncStatus,
      sourceDeviceId: Value(deviceId),
    );
    await db
        .into(db.planTasks)
        .insertOnConflictUpdate(updated.toCompanion(false));
    if (!upload) continue;
    await outbox.enqueueOrReplacePendingUpsert(
      tableName: GoalsSyncTables.planTasks,
      recordRemoteId: updated.remoteId,
      payloadJson: await refs.taskPayload(updated),
      baseVersion: 0,
    );
    queued++;
  }

  final reviews =
      await (db.select(db.weeklyReviews)..where(
            (r) =>
                r.userId.isNull() |
                r.syncStatus.equals(SyncRecordStatuses.localOnly),
          ))
          .get();
  for (final row in reviews) {
    final upload = row.deletedAt == null;
    final updated = row.copyWith(
      userId: Value(userId),
      syncStatus: upload ? pending : row.syncStatus,
      sourceDeviceId: Value(deviceId),
    );
    await db
        .into(db.weeklyReviews)
        .insertOnConflictUpdate(updated.toCompanion(false));
    if (!upload) continue;
    await outbox.enqueueOrReplacePendingUpsert(
      tableName: GoalsSyncTables.weeklyReviews,
      recordRemoteId: updated.remoteId,
      payloadJson: await refs.reviewPayload(updated),
      baseVersion: 0,
    );
    queued++;
  }

  final sessions =
      await (db.select(db.focusSessions)..where(
            (r) =>
                r.userId.isNull() |
                r.syncStatus.equals(SyncRecordStatuses.localOnly),
          ))
          .get();
  for (final row in sessions) {
    final upload = row.deletedAt == null;
    final updated = row.copyWith(
      userId: Value(userId),
      syncStatus: upload ? pending : row.syncStatus,
      sourceDeviceId: Value(deviceId),
    );
    await db
        .into(db.focusSessions)
        .insertOnConflictUpdate(updated.toCompanion(false));
    if (!upload) continue;
    await outbox.enqueueOrReplacePendingUpsert(
      tableName: GoalsSyncTables.focusSessions,
      recordRemoteId: updated.remoteId,
      payloadJson: await refs.sessionPayload(updated),
      baseVersion: 0,
    );
    queued++;
  }
  return queued;
}
