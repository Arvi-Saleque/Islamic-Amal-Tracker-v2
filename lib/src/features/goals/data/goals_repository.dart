import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/sync/sync_device_id_service.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/sync/sync_outbox_dao.dart';
import '../../../core/sync/sync_outbox_writer.dart';
import '../../../core/sync/sync_repository_transaction.dart';
import '../../../core/sync/sync_write_identity.dart';
import 'sync/goals_sync.dart';

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final metadataDao = SyncMetadataDao(database);
  return GoalsRepository(
    database,
    currentUserIdReader: () =>
        metadataDao.getValue(SyncMetadataKeys.currentUserId),
  );
});

/// A milestone as the goal editor hands it over: [id] null = new.
class MilestoneDraft {
  const MilestoneDraft({this.id, required this.title, this.targetDate});

  final String? id;
  final String title;
  final DateTime? targetDate;
}

/// Goals, milestones and tasks (schema 31). Every change is written
/// together with its sync upload (phase 2b, migration 0062); for a guest
/// (no attached account) rows stay `local_only` and are adopted on sign-in
/// (`adoptLocalGoalRows`), like the day planner.
///
/// New rows get id == remoteId, so references (a milestone's goal, a task's
/// goal and milestone) are the same on every phone. Removing is a soft
/// delete (`deletedAt`); a row that never reached the cloud is not sent.
class GoalsRepository {
  GoalsRepository(
    this._db, {
    DateTime Function()? clock,
    SyncOutboxWriter? outboxWriter,
    SyncDeviceIdService? deviceIdService,
    Future<String?> Function()? currentUserIdReader,
  }) : _clock = clock ?? DateTime.now,
       _outboxWriter = outboxWriter ?? SyncOutboxWriter(SyncOutboxDao(_db)),
       _deviceIdService =
           deviceIdService ?? SyncDeviceIdService(SyncMetadataDao(_db)),
       _currentUserIdReader = currentUserIdReader ?? _noCurrentUserId,
       _requiresAttachedUserForSync = currentUserIdReader != null,
       _syncTransaction = SyncRepositoryTransaction(_db),
       _refs = GoalsSyncRefs(_db);

  final AppDatabase _db;
  final DateTime Function() _clock;
  final SyncOutboxWriter _outboxWriter;
  final SyncDeviceIdService _deviceIdService;
  final Future<String?> Function() _currentUserIdReader;
  final bool _requiresAttachedUserForSync;
  final SyncRepositoryTransaction _syncTransaction;
  final GoalsSyncRefs _refs;
  static const _uuid = Uuid();

  DateTime get _nowUtc => _clock().toUtc();

  static DateTime? _dateOnly(DateTime? value) =>
      value == null ? null : DateTime(value.year, value.month, value.day);

  static String? _clean(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  String _newId() => _uuid.v4();

  Future<SyncWriteIdentity> _syncIdentity() => resolveSyncWriteIdentity(
    currentUserIdReader: _currentUserIdReader,
    requiresAttachedUserForSync: _requiresAttachedUserForSync,
    deviceIdService: _deviceIdService,
  );

  /// Queues the upload of one change. [before] is the row's sync status and
  /// version before the change (null for a new row). A delete of a row that
  /// never reached the cloud is not sent.
  Future<void> _queue(
    SyncWriteIdentity identity, {
    required String table,
    required String remoteId,
    required Map<String, dynamic> payload,
    ({String status, int version})? before,
    bool delete = false,
  }) async {
    if (!identity.shouldEnqueueSync) return;
    final baseVersion = before == null
        ? 0
        : baseVersionForLocalOnlyRow(
            syncStatus: before.status,
            version: before.version,
          );
    if (delete) {
      if (before == null || before.status == SyncRecordStatuses.localOnly) {
        return;
      }
      await _outboxWriter.enqueueDelete(
        tableName: table,
        recordRemoteId: remoteId,
        payloadJson: payload,
        baseVersion: baseVersion,
      );
      return;
    }
    await _outboxWriter.enqueueUpsert(
      tableName: table,
      recordRemoteId: remoteId,
      payloadJson: payload,
      baseVersion: baseVersion,
    );
  }

  /// The sync status a row gets: a removed row that never reached the cloud
  /// stays `local_only`.
  static String _statusAfter(
    SyncWriteIdentity identity, {
    required String before,
    required bool removing,
  }) => removing && before == SyncRecordStatuses.localOnly
      ? SyncRecordStatuses.localOnly
      : identity.syncStatus;

  // Watch -------------------------------------------------------------------

  /// Live goals (reached ones too), in the user's order.
  Stream<List<Goal>> watchGoals() {
    final query = _db.select(_db.goals)
      ..where((g) => g.deletedAt.isNull() & g.isArchived.equals(false))
      ..orderBy([
        (g) => OrderingTerm.asc(g.sortOrder),
        (g) => OrderingTerm.asc(g.createdAt),
      ]);
    return query.watch();
  }

  /// Live milestones of every goal, in order.
  Stream<List<GoalMilestone>> watchMilestones() {
    final query = _db.select(_db.goalMilestones)
      ..where((m) => m.deletedAt.isNull())
      ..orderBy([
        (m) => OrderingTerm.asc(m.sortOrder),
        (m) => OrderingTerm.asc(m.createdAt),
      ]);
    return query.watch();
  }

  /// Live tasks.
  Stream<List<PlanTask>> watchTasks() {
    final query = _db.select(_db.planTasks)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch();
  }

  Future<Goal?> goalById(String id) => (_db.select(
    _db.goals,
  )..where((g) => g.id.equals(id) & g.deletedAt.isNull())).getSingleOrNull();

  Future<List<GoalMilestone>> milestonesOf(String goalId) =>
      (_db.select(_db.goalMilestones)
            ..where((m) => m.goalId.equals(goalId) & m.deletedAt.isNull())
            ..orderBy([(m) => OrderingTerm.asc(m.sortOrder)]))
          .get();

  Future<List<PlanTask>> tasksOf(String goalId) => (_db.select(
    _db.planTasks,
  )..where((t) => t.goalId.equals(goalId) & t.deletedAt.isNull())).get();

  // Goals -------------------------------------------------------------------

  /// Inserts a goal ([id] null) or updates one, with its milestones in the
  /// given order: drafts with an id are updated, new ones inserted, and
  /// milestones left out are removed (their tasks keep the goal and lose
  /// the milestone). Returns the goal id.
  Future<String> saveGoal({
    String? id,
    required String title,
    String? note,
    String? category,
    DateTime? targetDate,
    List<MilestoneDraft>? milestones,
  }) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    return _syncTransaction.runSyncWrite(() async {
      final existing = id == null ? null : await goalById(id);
      if (id != null && existing == null) {
        throw StateError('Goal $id was not found.');
      }
      final Goal row;
      if (existing == null) {
        final newId = _newId();
        row = Goal(
          id: newId,
          remoteId: newId,
          userId: identity.userId,
          title: title.trim(),
          note: _clean(note),
          category: _clean(category),
          targetDate: _dateOnly(targetDate),
          sortOrder: await _nextGoalOrder(),
          isArchived: false,
          syncStatus: identity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: identity.deviceId,
        );
        await _db.into(_db.goals).insert(row);
      } else {
        row = existing.copyWith(
          userId: Value(existing.userId ?? identity.userId),
          title: title.trim(),
          note: Value(_clean(note)),
          category: Value(_clean(category)),
          targetDate: Value(_dateOnly(targetDate)),
          syncStatus: identity.syncStatus,
          updatedAt: now,
          version: existing.version + 1,
          sourceDeviceId: Value(identity.deviceId),
        );
        await _db
            .into(_db.goals)
            .insertOnConflictUpdate(row.toCompanion(false));
      }
      await _queue(
        identity,
        table: GoalsSyncTables.goals,
        remoteId: row.remoteId,
        payload: await _refs.goalPayload(row),
        before: existing == null
            ? null
            : (status: existing.syncStatus, version: existing.version),
      );
      if (milestones != null) {
        await _syncMilestones(row.id, milestones, now, identity);
      }
      return row.id;
    });
  }

  Future<int> _nextGoalOrder() async {
    final maxOrder = _db.goals.sortOrder.max();
    final row = await (_db.selectOnly(
      _db.goals,
    )..addColumns([maxOrder])).getSingle();
    return (row.read(maxOrder) ?? -1) + 1;
  }

  Future<void> _syncMilestones(
    String goalId,
    List<MilestoneDraft> drafts,
    DateTime now,
    SyncWriteIdentity identity,
  ) async {
    final current = await milestonesOf(goalId);
    final keptIds = {for (final d in drafts) ?d.id};
    for (final old in current) {
      if (!keptIds.contains(old.id)) {
        await _removeMilestone(old, now, identity);
      }
    }
    var order = 0;
    for (final draft in drafts) {
      final title = draft.title.trim();
      if (title.isEmpty) continue;
      final existing = current.where((m) => m.id == draft.id).firstOrNull;
      final target = _dateOnly(draft.targetDate);
      if (existing == null) {
        final newId = _newId();
        final row = GoalMilestone(
          id: newId,
          remoteId: newId,
          userId: identity.userId,
          goalId: goalId,
          title: title,
          targetDate: target,
          sortOrder: order,
          syncStatus: identity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: identity.deviceId,
        );
        await _db.into(_db.goalMilestones).insert(row);
        await _queue(
          identity,
          table: GoalsSyncTables.goalMilestones,
          remoteId: row.remoteId,
          payload: await _refs.milestonePayload(row),
        );
      } else if (existing.title != title ||
          existing.targetDate != target ||
          existing.sortOrder != order) {
        await _writeMilestone(
          existing,
          existing.copyWith(
            title: title,
            targetDate: Value(target),
            sortOrder: order,
          ),
          now,
          identity,
        );
      }
      order++;
    }
  }

  /// Writes [changed] (a copy of [before] with new values) with the change
  /// metadata, and queues it.
  Future<void> _writeMilestone(
    GoalMilestone before,
    GoalMilestone changed,
    DateTime now,
    SyncWriteIdentity identity, {
    bool removing = false,
  }) async {
    final row = changed.copyWith(
      userId: Value(before.userId ?? identity.userId),
      deletedAt: removing ? Value(now) : Value(changed.deletedAt),
      syncStatus: _statusAfter(
        identity,
        before: before.syncStatus,
        removing: removing,
      ),
      updatedAt: now,
      version: before.version + 1,
      sourceDeviceId: Value(identity.deviceId),
    );
    await _db
        .into(_db.goalMilestones)
        .insertOnConflictUpdate(row.toCompanion(false));
    await _queue(
      identity,
      table: GoalsSyncTables.goalMilestones,
      remoteId: row.remoteId,
      payload: await _refs.milestonePayload(row),
      before: (status: before.syncStatus, version: before.version),
      delete: removing,
    );
  }

  Future<void> _removeMilestone(
    GoalMilestone milestone,
    DateTime now,
    SyncWriteIdentity identity,
  ) async {
    await _writeMilestone(milestone, milestone, now, identity, removing: true);
    final tasks =
        await (_db.select(_db.planTasks)..where(
              (t) => t.milestoneId.equals(milestone.id) & t.deletedAt.isNull(),
            ))
            .get();
    for (final task in tasks) {
      await _writeTask(
        task,
        task.copyWith(milestoneId: const Value(null)),
        now,
        identity,
      );
    }
  }

  Future<void> _writeGoal(
    Goal before,
    Goal changed,
    DateTime now,
    SyncWriteIdentity identity, {
    bool removing = false,
  }) async {
    final row = changed.copyWith(
      userId: Value(before.userId ?? identity.userId),
      deletedAt: removing ? Value(now) : Value(changed.deletedAt),
      syncStatus: _statusAfter(
        identity,
        before: before.syncStatus,
        removing: removing,
      ),
      updatedAt: now,
      version: before.version + 1,
      sourceDeviceId: Value(identity.deviceId),
    );
    await _db.into(_db.goals).insertOnConflictUpdate(row.toCompanion(false));
    await _queue(
      identity,
      table: GoalsSyncTables.goals,
      remoteId: row.remoteId,
      payload: await _refs.goalPayload(row),
      before: (status: before.syncStatus, version: before.version),
      delete: removing,
    );
  }

  /// Marks a goal reached (or open again).
  Future<void> setGoalReached(String id, bool reached) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final goal = await goalById(id);
      if (goal == null) return;
      await _writeGoal(
        goal,
        goal.copyWith(completedAt: Value(reached ? now : null)),
        now,
        identity,
      );
    });
  }

  /// Removes a goal and its milestones. With [withTasks] its tasks go too;
  /// otherwise they stay without a goal (keeping the goal's category).
  Future<void> deleteGoal(String id, {required bool withTasks}) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final goal = await goalById(id);
      if (goal == null) return;
      await _writeGoal(goal, goal, now, identity, removing: true);
      for (final milestone in await milestonesOf(id)) {
        await _writeMilestone(
          milestone,
          milestone,
          now,
          identity,
          removing: true,
        );
      }
      for (final task in await tasksOf(id)) {
        if (withTasks) {
          await _writeTask(task, task, now, identity, removing: true);
        } else {
          await _writeTask(
            task,
            task.copyWith(
              goalId: const Value(null),
              milestoneId: const Value(null),
              category: Value(task.category ?? goal.category),
            ),
            now,
            identity,
          );
        }
      }
    });
  }

  // Milestones --------------------------------------------------------------

  Future<void> setMilestoneDone(String id, bool done) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final milestone = await (_db.select(
        _db.goalMilestones,
      )..where((m) => m.id.equals(id))).getSingleOrNull();
      if (milestone == null || milestone.deletedAt != null) return;
      await _writeMilestone(
        milestone,
        milestone.copyWith(doneAt: Value(done ? now : null)),
        now,
        identity,
      );
    });
  }

  // Tasks -------------------------------------------------------------------

  /// Inserts a task ([id] null) or updates one. Returns the task id.
  Future<String> saveTask({
    String? id,
    required String title,
    String? note,
    String? goalId,
    String? milestoneId,
    DateTime? day,
    String? timeKey,
    int? estimateMinutes,
    String? category,
  }) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    final cleanGoal = _clean(goalId);
    final estimate = estimateMinutes == null || estimateMinutes <= 0
        ? null
        : estimateMinutes;
    return _syncTransaction.runSyncWrite(() async {
      final existing = id == null ? null : await _taskRow(id);
      if (id != null && existing == null) {
        throw StateError('Task $id was not found.');
      }
      if (existing == null) {
        final newId = _newId();
        final row = PlanTask(
          id: newId,
          remoteId: newId,
          userId: identity.userId,
          title: title.trim(),
          note: _clean(note),
          goalId: cleanGoal,
          milestoneId: cleanGoal == null ? null : _clean(milestoneId),
          day: _dateOnly(day),
          timeKey: _clean(timeKey),
          estimateMinutes: estimate,
          category: _clean(category),
          sortOrder: await _nextTaskOrder(),
          syncStatus: identity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: identity.deviceId,
        );
        await _db.into(_db.planTasks).insert(row);
        await _queue(
          identity,
          table: GoalsSyncTables.planTasks,
          remoteId: row.remoteId,
          payload: await _refs.taskPayload(row),
        );
        return newId;
      }
      await _writeTask(
        existing,
        existing.copyWith(
          title: title.trim(),
          note: Value(_clean(note)),
          goalId: Value(cleanGoal),
          milestoneId: Value(cleanGoal == null ? null : _clean(milestoneId)),
          day: Value(_dateOnly(day)),
          timeKey: Value(_clean(timeKey)),
          estimateMinutes: Value(estimate),
          category: Value(_clean(category)),
        ),
        now,
        identity,
      );
      return existing.id;
    });
  }

  Future<PlanTask?> _taskRow(String id) => (_db.select(
    _db.planTasks,
  )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();

  Future<int> _nextTaskOrder() async {
    final maxOrder = _db.planTasks.sortOrder.max();
    final row = await (_db.selectOnly(
      _db.planTasks,
    )..addColumns([maxOrder])).getSingle();
    return (row.read(maxOrder) ?? -1) + 1;
  }

  Future<void> _writeTask(
    PlanTask before,
    PlanTask changed,
    DateTime now,
    SyncWriteIdentity identity, {
    bool removing = false,
  }) async {
    final row = changed.copyWith(
      userId: Value(before.userId ?? identity.userId),
      deletedAt: removing ? Value(now) : Value(changed.deletedAt),
      syncStatus: _statusAfter(
        identity,
        before: before.syncStatus,
        removing: removing,
      ),
      updatedAt: now,
      version: before.version + 1,
      sourceDeviceId: Value(identity.deviceId),
    );
    await _db
        .into(_db.planTasks)
        .insertOnConflictUpdate(row.toCompanion(false));
    await _queue(
      identity,
      table: GoalsSyncTables.planTasks,
      remoteId: row.remoteId,
      payload: await _refs.taskPayload(row),
      before: (status: before.syncStatus, version: before.version),
      delete: removing,
    );
  }

  Future<void> _changeTask(
    String id,
    PlanTask Function(PlanTask task, DateTime now) change, {
    bool removing = false,
  }) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final task = await _taskRow(id);
      if (task == null) return;
      await _writeTask(
        task,
        change(task, now),
        now,
        identity,
        removing: removing,
      );
    });
  }

  Future<void> setTaskDone(String id, bool done) => _changeTask(
    id,
    (task, now) => task.copyWith(doneAt: Value(done ? now : null)),
  );

  /// Moves a task to [day] (null = no day), e.g. an overdue one to today.
  Future<void> moveTaskToDay(String id, DateTime? day) =>
      _changeTask(id, (task, now) => task.copyWith(day: Value(_dateOnly(day))));

  Future<void> deleteTask(String id) =>
      _changeTask(id, (task, now) => task, removing: true);

  /// Moves several tasks at once (the weekly review's leftover step):
  /// [moves] maps a task id to its new day (null = no day), [drop] are
  /// removed. One transaction.
  Future<void> rearrangeTasks({
    Map<String, DateTime?> moves = const {},
    Iterable<String> drop = const [],
  }) async {
    if (moves.isEmpty && drop.isEmpty) return;
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      for (final entry in moves.entries) {
        final task = await _taskRow(entry.key);
        if (task == null) continue;
        await _writeTask(
          task,
          task.copyWith(day: Value(_dateOnly(entry.value))),
          now,
          identity,
        );
      }
      for (final id in drop) {
        final task = await _taskRow(id);
        if (task == null) continue;
        await _writeTask(task, task, now, identity, removing: true);
      }
    });
  }

  // Weekly reviews (phase 2c) -----------------------------------------------

  /// Live reviews, newest week first.
  Stream<List<WeeklyReview>> watchReviews() {
    final query = _db.select(_db.weeklyReviews)
      ..where((r) => r.deletedAt.isNull())
      ..orderBy([(r) => OrderingTerm.desc(r.weekStart)]);
    return query.watch();
  }

  /// The review of the week starting on [weekStart], if any. With two rows
  /// for one week (both phones, before sync merged them) a finished one
  /// wins, then the newest.
  Future<WeeklyReview?> reviewOfWeek(DateTime weekStart) async {
    final rows =
        await (_db.select(_db.weeklyReviews)..where(
              (r) =>
                  r.weekStart.equalsValue(_dateOnly(weekStart)!) &
                  r.deletedAt.isNull(),
            ))
            .get();
    if (rows.isEmpty) return null;
    rows.sort((a, b) {
      final doneA = a.completedAt != null, doneB = b.completedAt != null;
      if (doneA != doneB) return doneA ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return rows.first;
  }

  /// Saves the review of the week starting on [weekStart] (made if there is
  /// none). [complete] marks it finished (and clears "not this week").
  /// Returns the review id.
  Future<String> saveReview({
    required DateTime weekStart,
    List<String> focusGoalIds = const [],
    String? wentWell,
    String? toChange,
    bool complete = true,
  }) => _writeReview(
    weekStart,
    (row, now) => row.copyWith(
      focusGoalIds: GoalsSyncMapper.encodeFocusIds(focusGoalIds),
      wentWell: Value(_clean(wentWell)),
      toChange: Value(_clean(toChange)),
      completedAt: Value(complete ? (row.completedAt ?? now) : null),
      dismissedAt: Value(complete ? null : row.dismissedAt),
    ),
  );

  /// "Not this week": the card goes away until the next week.
  Future<String> dismissReviewWeek(DateTime weekStart) => _writeReview(
    weekStart,
    (row, now) => row.copyWith(dismissedAt: Value(row.dismissedAt ?? now)),
  );

  /// Removes a review (its tasks and goals are untouched).
  Future<void> deleteReview(String id) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final row =
          await (_db.select(_db.weeklyReviews)
                ..where((r) => r.id.equals(id) & r.deletedAt.isNull()))
              .getSingleOrNull();
      if (row == null) return;
      await _putReview(row, row, now, identity, removing: true);
    });
  }

  Future<String> _writeReview(
    DateTime weekStart,
    WeeklyReview Function(WeeklyReview row, DateTime now) change,
  ) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    return _syncTransaction.runSyncWrite(() async {
      final existing = await reviewOfWeek(weekStart);
      if (existing != null) {
        await _putReview(existing, change(existing, now), now, identity);
        return existing.id;
      }
      final newId = _newId();
      final row = change(
        WeeklyReview(
          id: newId,
          remoteId: newId,
          userId: identity.userId,
          weekStart: _dateOnly(weekStart)!,
          focusGoalIds: '[]',
          syncStatus: identity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: identity.deviceId,
        ),
        now,
      );
      await _db.into(_db.weeklyReviews).insert(row);
      await _queue(
        identity,
        table: GoalsSyncTables.weeklyReviews,
        remoteId: row.remoteId,
        payload: await _refs.reviewPayload(row),
      );
      return newId;
    });
  }

  Future<void> _putReview(
    WeeklyReview before,
    WeeklyReview changed,
    DateTime now,
    SyncWriteIdentity identity, {
    bool removing = false,
  }) async {
    final row = changed.copyWith(
      userId: Value(before.userId ?? identity.userId),
      deletedAt: removing ? Value(now) : Value(changed.deletedAt),
      syncStatus: _statusAfter(
        identity,
        before: before.syncStatus,
        removing: removing,
      ),
      updatedAt: now,
      version: before.version + 1,
      sourceDeviceId: Value(identity.deviceId),
    );
    await _db
        .into(_db.weeklyReviews)
        .insertOnConflictUpdate(row.toCompanion(false));
    await _queue(
      identity,
      table: GoalsSyncTables.weeklyReviews,
      remoteId: row.remoteId,
      payload: await _refs.reviewPayload(row),
      before: (status: before.syncStatus, version: before.version),
      delete: removing,
    );
  }

  // Focus sessions (phase 3a) ----------------------------------------------

  /// Live focus sessions, newest day first.
  Stream<List<FocusSession>> watchSessions() {
    final query = _db.select(_db.focusSessions)
      ..where((s) => s.deletedAt.isNull())
      ..orderBy([
        (s) => OrderingTerm.desc(s.day),
        (s) => OrderingTerm.desc(s.createdAt),
      ]);
    return query.watch();
  }

  /// Saves a session ([id] null = new) and returns its id. Seconds are kept
  /// to 0..86400; an empty link is stored as none.
  Future<String> saveSession({
    String? id,
    required DateTime day,
    required String mode,
    required String source,
    DateTime? startedAt,
    DateTime? endedAt,
    int? plannedMinutes,
    required int focusSeconds,
    String? category,
    String? goalId,
    String? taskId,
    String? timeKey,
    String? note,
    int interruptions = 0,
  }) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    final seconds = focusSeconds.clamp(0, 86400);
    final planned = plannedMinutes == null || plannedMinutes <= 0
        ? null
        : plannedMinutes.clamp(1, 1440);
    return _syncTransaction.runSyncWrite(() async {
      final existing = id == null
          ? null
          : await (_db.select(_db.focusSessions)
                  ..where((s) => s.id.equals(id) & s.deletedAt.isNull()))
                .getSingleOrNull();
      if (id != null && existing == null) {
        throw StateError('Focus session $id was not found.');
      }
      if (existing == null) {
        final newId = _newId();
        final row = FocusSession(
          id: newId,
          remoteId: newId,
          userId: identity.userId,
          day: _dateOnly(day)!,
          mode: mode,
          source: source,
          startedAt: startedAt?.toUtc(),
          endedAt: endedAt?.toUtc(),
          plannedMinutes: planned,
          focusSeconds: seconds,
          category: _clean(category),
          goalId: _clean(goalId),
          taskId: _clean(taskId),
          timeKey: _clean(timeKey),
          note: _clean(note),
          interruptions: interruptions < 0 ? 0 : interruptions,
          syncStatus: identity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: identity.deviceId,
        );
        await _db.into(_db.focusSessions).insert(row);
        await _queue(
          identity,
          table: GoalsSyncTables.focusSessions,
          remoteId: row.remoteId,
          payload: await _refs.sessionPayload(row),
        );
        return newId;
      }
      await _putSession(
        existing,
        existing.copyWith(
          day: _dateOnly(day)!,
          mode: mode,
          source: source,
          startedAt: Value(startedAt?.toUtc()),
          endedAt: Value(endedAt?.toUtc()),
          plannedMinutes: Value(planned),
          focusSeconds: seconds,
          category: Value(_clean(category)),
          goalId: Value(_clean(goalId)),
          taskId: Value(_clean(taskId)),
          timeKey: Value(_clean(timeKey)),
          note: Value(_clean(note)),
          interruptions: interruptions < 0 ? 0 : interruptions,
        ),
        now,
        identity,
      );
      return existing.id;
    });
  }

  Future<void> deleteSession(String id) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final row =
          await (_db.select(_db.focusSessions)
                ..where((s) => s.id.equals(id) & s.deletedAt.isNull()))
              .getSingleOrNull();
      if (row == null) return;
      await _putSession(row, row, now, identity, removing: true);
    });
  }

  Future<void> _putSession(
    FocusSession before,
    FocusSession changed,
    DateTime now,
    SyncWriteIdentity identity, {
    bool removing = false,
  }) async {
    final row = changed.copyWith(
      userId: Value(before.userId ?? identity.userId),
      deletedAt: removing ? Value(now) : Value(changed.deletedAt),
      syncStatus: _statusAfter(
        identity,
        before: before.syncStatus,
        removing: removing,
      ),
      updatedAt: now,
      version: before.version + 1,
      sourceDeviceId: Value(identity.deviceId),
    );
    await _db
        .into(_db.focusSessions)
        .insertOnConflictUpdate(row.toCompanion(false));
    await _queue(
      identity,
      table: GoalsSyncTables.focusSessions,
      remoteId: row.remoteId,
      payload: await _refs.sessionPayload(row),
      before: (status: before.syncStatus, version: before.version),
      delete: removing,
    );
  }

  /// The statuses (`done`, `partial`, `skipped`) of "my day" blocks marked
  /// from [start] to [end] (calendar days, both included).
  Future<List<String>> blockStatusesBetween(
    DateTime start,
    DateTime end,
  ) async {
    final rows = await (_db.select(
      _db.blockDayStatuses,
    )..where((s) => s.deletedAt.isNull())).get();
    final from = _dateOnly(start)!, to = _dateOnly(end)!;
    return [
      for (final row in rows)
        if (!row.day.isBefore(from) && !row.day.isAfter(to)) row.status,
    ];
  }
}

Future<String?> _noCurrentUserId() async => null;
