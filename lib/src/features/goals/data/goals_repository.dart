import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) {
  return GoalsRepository(ref.watch(appDatabaseProvider));
});

/// A milestone as the goal editor hands it over: [id] null = new.
class MilestoneDraft {
  const MilestoneDraft({this.id, required this.title, this.targetDate});

  final String? id;
  final String title;
  final DateTime? targetDate;
}

/// Goals, milestones and tasks (planner phase 2a, schema 31).
///
/// Phase 2a keeps every row on this phone (`local_only`); phase 2b adds the
/// sync upload and adopts these rows on sign-in, like the day planner did
/// in 1a/1b. Do not release 2a without 2b: sign-out clears local rows.
///
/// New rows get id == remoteId, so references (a milestone's goal, a task's
/// goal and milestone) are the same on every phone once they sync.
/// Removing is a soft delete (`deletedAt`), as sync needs.
class GoalsRepository {
  GoalsRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;
  static const _uuid = Uuid();

  DateTime get _nowUtc => _clock().toUtc();

  static DateTime? _dateOnly(DateTime? value) =>
      value == null ? null : DateTime(value.year, value.month, value.day);

  static String? _clean(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  String _newId() => _uuid.v4();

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
  }) {
    final now = _nowUtc;
    return _db.transaction(() async {
      final String goalId;
      if (id == null) {
        goalId = _newId();
        await _db
            .into(_db.goals)
            .insert(
              GoalsCompanion.insert(
                id: goalId,
                remoteId: Value(goalId),
                title: title.trim(),
                note: Value(_clean(note)),
                category: Value(_clean(category)),
                targetDate: Value(_dateOnly(targetDate)),
                sortOrder: Value(await _nextGoalOrder()),
                syncStatus: Value(SyncStatus.localOnly.value),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else {
        final existing = await goalById(id);
        if (existing == null) throw StateError('Goal $id was not found.');
        goalId = id;
        await (_db.update(_db.goals)..where((g) => g.id.equals(id))).write(
          GoalsCompanion(
            title: Value(title.trim()),
            note: Value(_clean(note)),
            category: Value(_clean(category)),
            targetDate: Value(_dateOnly(targetDate)),
            updatedAt: Value(now),
            version: Value(existing.version + 1),
          ),
        );
      }
      if (milestones != null) {
        await _syncMilestones(goalId, milestones, now);
      }
      return goalId;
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
  ) async {
    final current = await milestonesOf(goalId);
    final keptIds = {for (final d in drafts) ?d.id};
    for (final old in current) {
      if (!keptIds.contains(old.id)) await _removeMilestone(old, now);
    }
    var order = 0;
    for (final draft in drafts) {
      final title = draft.title.trim();
      if (title.isEmpty) continue;
      final existing = current.where((m) => m.id == draft.id).firstOrNull;
      if (existing == null) {
        final newId = _newId();
        await _db
            .into(_db.goalMilestones)
            .insert(
              GoalMilestonesCompanion.insert(
                id: newId,
                remoteId: Value(newId),
                goalId: goalId,
                title: title,
                targetDate: Value(_dateOnly(draft.targetDate)),
                sortOrder: Value(order),
                syncStatus: Value(SyncStatus.localOnly.value),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else {
        final changed =
            existing.title != title ||
            existing.targetDate != _dateOnly(draft.targetDate) ||
            existing.sortOrder != order;
        if (changed) {
          await (_db.update(
            _db.goalMilestones,
          )..where((m) => m.id.equals(existing.id))).write(
            GoalMilestonesCompanion(
              title: Value(title),
              targetDate: Value(_dateOnly(draft.targetDate)),
              sortOrder: Value(order),
              updatedAt: Value(now),
              version: Value(existing.version + 1),
            ),
          );
        }
      }
      order++;
    }
  }

  Future<void> _removeMilestone(GoalMilestone milestone, DateTime now) async {
    await (_db.update(
      _db.goalMilestones,
    )..where((m) => m.id.equals(milestone.id))).write(
      GoalMilestonesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        version: Value(milestone.version + 1),
      ),
    );
    final tasks = await (_db.select(
      _db.planTasks,
    )..where((t) => t.milestoneId.equals(milestone.id))).get();
    for (final task in tasks) {
      await (_db.update(
        _db.planTasks,
      )..where((t) => t.id.equals(task.id))).write(
        PlanTasksCompanion(
          milestoneId: const Value(null),
          updatedAt: Value(now),
          version: Value(task.version + 1),
        ),
      );
    }
  }

  /// Marks a goal reached (or open again).
  Future<void> setGoalReached(String id, bool reached) async {
    final goal = await goalById(id);
    if (goal == null) return;
    final now = _nowUtc;
    await (_db.update(_db.goals)..where((g) => g.id.equals(id))).write(
      GoalsCompanion(
        completedAt: Value(reached ? now : null),
        updatedAt: Value(now),
        version: Value(goal.version + 1),
      ),
    );
  }

  /// Removes a goal and its milestones. With [withTasks] its tasks go too;
  /// otherwise they stay without a goal.
  Future<void> deleteGoal(String id, {required bool withTasks}) {
    final now = _nowUtc;
    return _db.transaction(() async {
      final goal = await goalById(id);
      if (goal == null) return;
      await (_db.update(_db.goals)..where((g) => g.id.equals(id))).write(
        GoalsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          version: Value(goal.version + 1),
        ),
      );
      for (final milestone in await milestonesOf(id)) {
        await (_db.update(
          _db.goalMilestones,
        )..where((m) => m.id.equals(milestone.id))).write(
          GoalMilestonesCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            version: Value(milestone.version + 1),
          ),
        );
      }
      for (final task in await tasksOf(id)) {
        await (_db.update(
          _db.planTasks,
        )..where((t) => t.id.equals(task.id))).write(
          withTasks
              ? PlanTasksCompanion(
                  deletedAt: Value(now),
                  updatedAt: Value(now),
                  version: Value(task.version + 1),
                )
              : PlanTasksCompanion(
                  goalId: const Value(null),
                  milestoneId: const Value(null),
                  // Keeps the goal's category on the task.
                  category: Value(task.category ?? goal.category),
                  updatedAt: Value(now),
                  version: Value(task.version + 1),
                ),
        );
      }
    });
  }

  // Milestones --------------------------------------------------------------

  Future<void> setMilestoneDone(String id, bool done) async {
    final milestone = await (_db.select(
      _db.goalMilestones,
    )..where((m) => m.id.equals(id))).getSingleOrNull();
    if (milestone == null || milestone.deletedAt != null) return;
    final now = _nowUtc;
    await (_db.update(
      _db.goalMilestones,
    )..where((m) => m.id.equals(id))).write(
      GoalMilestonesCompanion(
        doneAt: Value(done ? now : null),
        updatedAt: Value(now),
        version: Value(milestone.version + 1),
      ),
    );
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
    final now = _nowUtc;
    final cleanGoal = _clean(goalId);
    final values = PlanTasksCompanion(
      title: Value(title.trim()),
      note: Value(_clean(note)),
      goalId: Value(cleanGoal),
      milestoneId: Value(cleanGoal == null ? null : _clean(milestoneId)),
      day: Value(_dateOnly(day)),
      timeKey: Value(_clean(timeKey)),
      estimateMinutes: Value(
        estimateMinutes == null || estimateMinutes <= 0
            ? null
            : estimateMinutes,
      ),
      category: Value(_clean(category)),
      updatedAt: Value(now),
    );
    if (id == null) {
      final newId = _newId();
      await _db
          .into(_db.planTasks)
          .insert(
            values.copyWith(
              id: Value(newId),
              remoteId: Value(newId),
              sortOrder: Value(await _nextTaskOrder()),
              syncStatus: Value(SyncStatus.localOnly.value),
              createdAt: Value(now),
            ),
          );
      return newId;
    }
    final existing = await _taskRow(id);
    if (existing == null) throw StateError('Task $id was not found.');
    await (_db.update(_db.planTasks)..where((t) => t.id.equals(id))).write(
      values.copyWith(version: Value(existing.version + 1)),
    );
    return id;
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

  Future<void> setTaskDone(String id, bool done) => _updateTask(
    id,
    (task, now) => PlanTasksCompanion(doneAt: Value(done ? now : null)),
  );

  /// Moves a task to [day] (null = no day), e.g. an overdue one to today.
  Future<void> moveTaskToDay(String id, DateTime? day) => _updateTask(
    id,
    (task, now) => PlanTasksCompanion(day: Value(_dateOnly(day))),
  );

  Future<void> deleteTask(String id) => _updateTask(
    id,
    (task, now) => PlanTasksCompanion(deletedAt: Value(now)),
  );

  Future<void> _updateTask(
    String id,
    PlanTasksCompanion Function(PlanTask task, DateTime now) change,
  ) async {
    final task = await _taskRow(id);
    if (task == null) return;
    final now = _nowUtc;
    await (_db.update(_db.planTasks)..where((t) => t.id.equals(id))).write(
      change(task, now).copyWith(
        updatedAt: Value(now),
        version: Value(task.version + 1),
      ),
    );
  }
}
