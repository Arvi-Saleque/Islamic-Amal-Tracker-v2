import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../data/goals_repository.dart';
import '../../domain/goal_rules.dart';

final goalsProvider = StreamProvider<List<Goal>>((ref) {
  return ref.watch(goalsRepositoryProvider).watchGoals();
});

final goalMilestonesProvider = StreamProvider<List<GoalMilestone>>((ref) {
  return ref.watch(goalsRepositoryProvider).watchMilestones();
});

final planTasksProvider = StreamProvider<List<PlanTask>>((ref) {
  return ref.watch(goalsRepositoryProvider).watchTasks();
});

/// Goals by id (reached ones too).
final goalsByIdProvider = Provider<Map<String, Goal>>((ref) {
  final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
  return {for (final goal in goals) goal.id: goal};
});

/// Milestones grouped by goal id, in order.
final milestonesByGoalProvider = Provider<Map<String, List<GoalMilestone>>>((
  ref,
) {
  final all = ref.watch(goalMilestonesProvider).value ?? const [];
  final map = <String, List<GoalMilestone>>{};
  for (final milestone in all) {
    (map[milestone.goalId] ??= []).add(milestone);
  }
  return map;
});

/// Tasks grouped by goal id (tasks without a goal under '').
final tasksByGoalProvider = Provider<Map<String, List<PlanTask>>>((ref) {
  final all = ref.watch(planTasksProvider).value ?? const [];
  final map = <String, List<PlanTask>>{};
  for (final task in all) {
    (map[task.goalId ?? ''] ??= []).add(task);
  }
  return map;
});

/// The tasks of one day (done ones too), sorted.
final tasksOfDayProvider = Provider.family<List<PlanTask>, DateTime>((
  ref,
  day,
) {
  final all = ref.watch(planTasksProvider).value ?? const [];
  return sortedTasks(all.where((task) => taskIsOnDay(task, day)));
});

/// Open tasks whose day has passed.
final overdueTasksProvider = Provider<List<PlanTask>>((ref) {
  final today = ref.watch(todayDateProvider);
  final all = ref.watch(planTasksProvider).value ?? const [];
  return sortedTasks(
    all.where((task) => taskBucket(task, today) == TaskBucket.overdue),
  );
});

/// The routine page's tabs.
enum RoutinePageTab { today, goals, time }

final routinePageTabProvider =
    NotifierProvider<RoutinePageTabController, RoutinePageTab>(
      RoutinePageTabController.new,
    );

class RoutinePageTabController extends Notifier<RoutinePageTab> {
  @override
  RoutinePageTab build() => RoutinePageTab.today;

  void show(RoutinePageTab tab) => state = tab;
}
