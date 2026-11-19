import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/data/goals_repository.dart';

void main() {
  late AppDatabase db;
  late GoalsRepository repo;
  var now = DateTime.utc(2026, 11, 1, 6);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime.utc(2026, 11, 1, 6);
    // A guest: rows stay on this phone (sync is in goals_sync_test.dart).
    repo = GoalsRepository(
      db,
      clock: () => now,
      deviceIdService: SyncDeviceIdService(
        SyncMetadataDao(db),
        localStore: MemorySyncDeviceIdLocalStore(),
      ),
      currentUserIdReader: () async => null,
    );
  });

  tearDown(() => db.close());

  Future<List<GoalMilestone>> liveSteps(String goalId) =>
      repo.milestonesOf(goalId);

  test('a goal is saved with its steps, on this phone only', () async {
    final id = await repo.saveGoal(
      title: '  Learn Flutter ',
      category: 'skill',
      targetDate: DateTime(2026, 12, 31, 15),
      note: '   ',
      milestones: const [
        MilestoneDraft(title: 'Dart'),
        MilestoneDraft(title: '  '),
        MilestoneDraft(title: 'First app'),
      ],
    );

    final goal = (await repo.goalById(id))!;
    expect(goal.title, 'Learn Flutter');
    expect(goal.remoteId, id);
    expect(goal.note, isNull);
    expect(goal.category, 'skill');
    expect(goal.targetDate, DateTime(2026, 12, 31));
    expect(goal.syncStatus, 'local_only');
    expect(goal.completedAt, isNull);

    final steps = await liveSteps(id);
    expect(steps.map((m) => m.title), ['Dart', 'First app']);
    expect(steps.map((m) => m.sortOrder), [0, 1]);
    expect(steps.every((m) => m.remoteId == m.id), isTrue);
  });

  test('every field but the title can be cleared', () async {
    final id = await repo.saveGoal(
      title: 'Goal',
      category: 'study',
      targetDate: DateTime(2026, 12, 1),
      note: 'note',
    );
    await repo.saveGoal(id: id, title: 'Goal');
    final goal = (await repo.goalById(id))!;
    expect(goal.category, isNull);
    expect(goal.targetDate, isNull);
    expect(goal.note, isNull);
    expect(goal.version, 2);
  });

  test('editing steps keeps, renames, adds and removes them', () async {
    final id = await repo.saveGoal(
      title: 'Goal',
      milestones: const [
        MilestoneDraft(title: 'A'),
        MilestoneDraft(title: 'B'),
      ],
    );
    final steps = await liveSteps(id);
    final a = steps[0], b = steps[1];
    final taskId = await repo.saveTask(
      title: 'Task on B',
      goalId: id,
      milestoneId: b.id,
    );

    await repo.saveGoal(
      id: id,
      title: 'Goal',
      milestones: [
        const MilestoneDraft(title: 'New first'),
        MilestoneDraft(id: a.id, title: 'A renamed'),
      ],
    );

    final after = await liveSteps(id);
    expect(after.map((m) => m.title), ['New first', 'A renamed']);
    expect(after[1].id, a.id);
    // B is gone; its task keeps the goal and loses the step.
    final task = (await repo.tasksOf(id)).single;
    expect(task.id, taskId);
    expect(task.milestoneId, isNull);
    expect(task.goalId, id);
  });

  test('a goal can be marked reached and opened again', () async {
    final id = await repo.saveGoal(title: 'Goal');
    await repo.setGoalReached(id, true);
    // Drift reads times back in local time.
    expect((await repo.goalById(id))!.completedAt!.toUtc(), now);
    await repo.setGoalReached(id, false);
    expect((await repo.goalById(id))!.completedAt, isNull);
  });

  test('deleting a goal can keep its tasks without the goal', () async {
    final id = await repo.saveGoal(
      title: 'Goal',
      category: 'study',
      milestones: const [MilestoneDraft(title: 'A')],
    );
    final step = (await liveSteps(id)).single;
    final taskId = await repo.saveTask(
      title: 'Task',
      goalId: id,
      milestoneId: step.id,
    );

    await repo.deleteGoal(id, withTasks: false);

    expect(await repo.goalById(id), isNull);
    expect(await liveSteps(id), isEmpty);
    final task = (await repo.watchTasks().first).single;
    expect(task.id, taskId);
    expect(task.goalId, isNull);
    expect(task.milestoneId, isNull);
    expect(task.category, 'study');
  });

  test('deleting a goal with its tasks removes them too', () async {
    final id = await repo.saveGoal(title: 'Goal');
    await repo.saveTask(title: 'Task', goalId: id);
    await repo.saveTask(title: 'Other');

    await repo.deleteGoal(id, withTasks: true);

    final tasks = await repo.watchTasks().first;
    expect(tasks.map((t) => t.title), ['Other']);
    // Soft deletes, so sync can send them later.
    final all = await db.select(db.planTasks).get();
    expect(all, hasLength(2));
  });

  test('a task is saved with a day and time, ticked and moved', () async {
    final id = await repo.saveTask(
      title: ' Chapter 3 ',
      day: DateTime(2026, 10, 30, 22),
      timeKey: 'after_dhuhr',
      estimateMinutes: 45,
    );
    var task = (await repo.watchTasks().first).single;
    expect(task.title, 'Chapter 3');
    expect(task.day, DateTime(2026, 10, 30));
    expect(task.timeKey, 'after_dhuhr');
    expect(task.estimateMinutes, 45);
    expect(task.remoteId, id);
    expect(task.syncStatus, 'local_only');

    await repo.setTaskDone(id, true);
    task = (await repo.watchTasks().first).single;
    expect(task.doneAt!.toUtc(), now);

    await repo.setTaskDone(id, false);
    await repo.moveTaskToDay(id, DateTime(2026, 11, 1));
    task = (await repo.watchTasks().first).single;
    expect(task.doneAt, isNull);
    expect(task.day, DateTime(2026, 11, 1));
    expect(task.version, 4);
  });

  test(
    'a task without a goal drops a step; zero estimate means none',
    () async {
      final id = await repo.saveTask(
        title: 'Task',
        milestoneId: 'stray',
        estimateMinutes: 0,
        timeKey: '  ',
      );
      final task = (await repo.watchTasks().first).single;
      expect(task.id, id);
      expect(task.milestoneId, isNull);
      expect(task.estimateMinutes, isNull);
      expect(task.timeKey, isNull);
    },
  );

  test('a deleted task leaves the lists', () async {
    final id = await repo.saveTask(title: 'Task');
    await repo.deleteTask(id);
    expect(await repo.watchTasks().first, isEmpty);
  });
}
