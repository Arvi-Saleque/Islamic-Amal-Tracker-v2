import '../../../core/database/app_database.dart';

/// How far a goal is: its milestones when it has any, else its tasks.
class GoalProgress {
  const GoalProgress({
    required this.done,
    required this.total,
    required this.fromMilestones,
  });

  final int done;
  final int total;

  /// True when counted by milestones, false when by tasks.
  final bool fromMilestones;

  /// 0..1, or null when there is nothing to count.
  double? get ratio => total == 0 ? null : done / total;
}

GoalProgress goalProgress({
  required Iterable<GoalMilestone> milestones,
  required Iterable<PlanTask> tasks,
}) {
  final steps = milestones.where((m) => m.deletedAt == null).toList();
  if (steps.isNotEmpty) {
    return GoalProgress(
      done: steps.where((m) => m.doneAt != null).length,
      total: steps.length,
      fromMilestones: true,
    );
  }
  final live = tasks.where((t) => t.deletedAt == null).toList();
  return GoalProgress(
    done: live.where((t) => t.doneAt != null).length,
    total: live.length,
    fromMilestones: false,
  );
}

DateTime goalDateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Days from [today] to [target] (0 = today, negative = past), or null.
int? goalDaysLeft(DateTime? target, DateTime today) {
  if (target == null) return null;
  // Calendar days, not 24-hour periods (safe across DST).
  final a = DateTime.utc(today.year, today.month, today.day);
  final b = DateTime.utc(target.year, target.month, target.day);
  return b.difference(a).inDays;
}

/// Where a task is listed.
enum TaskBucket {
  /// Not done and its day has passed.
  overdue,

  /// Its day is today (done or not).
  today,

  /// Its day is after today.
  upcoming,

  /// It has no day and is not done.
  noDate,

  /// Done, with no day or a past day (a done task of today or later stays
  /// under that day).
  done,
}

TaskBucket taskBucket(PlanTask task, DateTime today) {
  final day = task.day;
  if (day == null) {
    return task.doneAt == null ? TaskBucket.noDate : TaskBucket.done;
  }
  final left = goalDaysLeft(day, today)!;
  if (left == 0) return TaskBucket.today;
  if (left > 0) return TaskBucket.upcoming;
  return task.doneAt == null ? TaskBucket.overdue : TaskBucket.done;
}

/// True when the task's day is [day] (overdue tasks are listed separately,
/// see [TaskBucket.overdue]).
bool taskIsOnDay(PlanTask task, DateTime day) {
  final taskDay = task.day;
  if (taskDay == null) return false;
  return goalDaysLeft(taskDay, day) == 0;
}

/// Open tasks first, then by day (no day last), then the user's order, then
/// when they were made.
int compareTasks(PlanTask a, PlanTask b) {
  final doneA = a.doneAt != null, doneB = b.doneAt != null;
  if (doneA != doneB) return doneA ? 1 : -1;
  final dayA = a.day, dayB = b.day;
  if (dayA != dayB) {
    if (dayA == null) return 1;
    if (dayB == null) return -1;
    final byDay = dayA.compareTo(dayB);
    if (byDay != 0) return byDay;
  }
  final byOrder = a.sortOrder.compareTo(b.sortOrder);
  if (byOrder != 0) return byOrder;
  return a.createdAt.compareTo(b.createdAt);
}

List<PlanTask> sortedTasks(Iterable<PlanTask> tasks) =>
    tasks.toList()..sort(compareTasks);

/// The category a task shows: its goal's when it has one, else its own.
String? taskCategory(PlanTask task, Goal? goal) =>
    goal?.category ?? task.category;

/// A goal is overdue when it is not reached and its target date passed.
bool goalIsOverdue(Goal goal, DateTime today) {
  if (goal.completedAt != null) return false;
  final left = goalDaysLeft(goal.targetDate, today);
  return left != null && left < 0;
}
