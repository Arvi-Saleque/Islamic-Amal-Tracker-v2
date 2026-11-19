import '../../../core/database/app_database.dart';
import 'goal_rules.dart';

/// The weekly review (planner phase 2c). A week ends on the review day
/// (Friday by default, the user can pick another), so with Friday a week is
/// Saturday to Friday.

/// One week: [start] and [end] are calendar days, 7 days apart minus one.
class ReviewWeek {
  ReviewWeek(DateTime start)
    : start = goalDateOnly(start),
      end = goalDateOnly(DateTime(start.year, start.month, start.day + 6));

  final DateTime start;
  final DateTime end;

  bool contains(DateTime day) {
    final d = goalDateOnly(day);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  /// The 7 days in order.
  List<DateTime> get days => [
    for (var i = 0; i < 7; i++)
      DateTime(start.year, start.month, start.day + i),
  ];

  ReviewWeek get next =>
      ReviewWeek(DateTime(start.year, start.month, start.day + 7));

  ReviewWeek get previous =>
      ReviewWeek(DateTime(start.year, start.month, start.day - 7));

  @override
  bool operator ==(Object other) => other is ReviewWeek && other.start == start;

  @override
  int get hashCode => start.hashCode;

  @override
  String toString() => 'ReviewWeek($start..$end)';
}

/// The week [day] falls in, for a week ending on [reviewDay]
/// (`DateTime.monday` .. `DateTime.sunday`).
ReviewWeek reviewWeekContaining(DateTime day, int reviewDay) {
  final d = goalDateOnly(day);
  final daysToEnd = (reviewDay - d.weekday) % 7;
  final end = DateTime(d.year, d.month, d.day + daysToEnd);
  return ReviewWeek(DateTime(end.year, end.month, end.day - 6));
}

/// The day after [reviewDay].
int _dayAfter(int reviewDay) => reviewDay % 7 + 1;

/// The week the review is about on [today]: on the day after the review day
/// the week that just ended, otherwise the running week.
ReviewWeek reviewWeekFor(DateTime today, int reviewDay) {
  final d = goalDateOnly(today);
  if (d.weekday == _dayAfter(reviewDay)) {
    return reviewWeekContaining(
      DateTime(d.year, d.month, d.day - 1),
      reviewDay,
    );
  }
  return reviewWeekContaining(d, reviewDay);
}

/// The review card shows on the review day and the day after.
bool isReviewCardDay(DateTime today, int reviewDay) {
  final weekday = goalDateOnly(today).weekday;
  return weekday == reviewDay || weekday == _dayAfter(reviewDay);
}

/// The next review day on or after [today].
DateTime nextReviewDay(DateTime today, int reviewDay) {
  final d = goalDateOnly(today);
  return DateTime(d.year, d.month, d.day + (reviewDay - d.weekday) % 7);
}

/// A goal's line in the summary.
class WeeklyGoalLine {
  const WeeklyGoalLine({
    required this.goal,
    required this.progress,
    required this.doneThisWeek,
    required this.open,
    required this.daysLeft,
    required this.reachedThisWeek,
  });

  final Goal goal;
  final GoalProgress progress;

  /// Tasks of the goal done during the week.
  final int doneThisWeek;

  /// Tasks of the goal not done yet.
  final int open;

  /// Days to the target date from the week's end (negative = passed).
  final int? daysLeft;
  final bool reachedThisWeek;

  bool get isOverdue => !reachedThisWeek && (daysLeft ?? 0) < 0;

  /// The target date is within the next 7 days after the week.
  bool get isDueSoon =>
      !reachedThisWeek && daysLeft != null && daysLeft! >= 0 && daysLeft! <= 7;
}

/// What happened in a week, from the goals and tasks.
class WeeklySummary {
  const WeeklySummary({
    required this.week,
    required this.tasksDone,
    required this.tasksPlanned,
    required this.leftover,
    required this.goals,
    required this.blocksDone,
    required this.blocksPartial,
    required this.blocksSkipped,
  });

  final ReviewWeek week;

  /// Tasks ticked during the week (any planned day).
  final int tasksDone;

  /// Tasks that had a day in the week.
  final int tasksPlanned;

  /// Not done tasks with a day up to the week's end (this week's and older).
  final List<PlanTask> leftover;

  /// Active goals and goals reached during the week.
  final List<WeeklyGoalLine> goals;

  /// "My day" blocks marked during the week.
  final int blocksDone;
  final int blocksPartial;
  final int blocksSkipped;

  int get goalsReached => goals.where((g) => g.reachedThisWeek).length;

  bool get isEmpty =>
      tasksDone == 0 &&
      tasksPlanned == 0 &&
      leftover.isEmpty &&
      goals.isEmpty &&
      blocksDone + blocksPartial + blocksSkipped == 0;
}

/// Builds the summary of [week]. [blockStatuses] are the week's block
/// statuses (`done`, `partial`, `skipped`).
WeeklySummary weeklySummary({
  required ReviewWeek week,
  required List<Goal> goals,
  required List<GoalMilestone> milestones,
  required List<PlanTask> tasks,
  Iterable<String> blockStatuses = const [],
}) {
  final live = tasks.where((t) => t.deletedAt == null).toList();
  bool doneInWeek(PlanTask t) =>
      t.doneAt != null && week.contains(t.doneAt!.toLocal());

  final leftover = sortedTasks(
    live.where(
      (t) => t.doneAt == null && t.day != null && !t.day!.isAfter(week.end),
    ),
  );

  final lines = <WeeklyGoalLine>[];
  for (final goal in goals.where((g) => g.deletedAt == null && !g.isArchived)) {
    final reachedThisWeek =
        goal.completedAt != null && week.contains(goal.completedAt!.toLocal());
    // Goals reached before the week are left out.
    if (goal.completedAt != null && !reachedThisWeek) continue;
    final goalTasks = live.where((t) => t.goalId == goal.id).toList();
    lines.add(
      WeeklyGoalLine(
        goal: goal,
        progress: goalProgress(
          milestones: milestones.where((m) => m.goalId == goal.id),
          tasks: goalTasks,
        ),
        doneThisWeek: goalTasks.where(doneInWeek).length,
        open: goalTasks.where((t) => t.doneAt == null).length,
        daysLeft: goalDaysLeft(goal.targetDate, week.end),
        reachedThisWeek: reachedThisWeek,
      ),
    );
  }

  final statuses = blockStatuses.toList();
  return WeeklySummary(
    week: week,
    tasksDone: live.where(doneInWeek).length,
    tasksPlanned: live
        .where((t) => t.day != null && week.contains(t.day!))
        .length,
    leftover: leftover,
    goals: lines,
    blocksDone: statuses.where((s) => s == 'done').length,
    blocksPartial: statuses.where((s) => s == 'partial').length,
    blocksSkipped: statuses.where((s) => s == 'skipped').length,
  );
}

/// Where a leftover task goes in the review.
enum LeftoverChoice {
  /// To a day of the next week (the review picks which).
  moveToDay,

  /// Kept without a day.
  noDate,

  /// Removed.
  drop,

  /// Left as it is (still overdue).
  keep,
}
