import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../data/goals_repository.dart';
import '../providers/goals_providers.dart';
import '../sheets/task_editor_sheet.dart';
import 'goal_widgets.dart';

/// The day's tasks that sit under no time on the timeline (no time, or a
/// time not on this day), and on today the open tasks of earlier days with
/// "Move to today". Nothing at all when there are none.
class DayTasksCard extends ConsumerWidget {
  const DayTasksCard({
    required this.day,
    required this.timelineKeys,
    required this.isToday,
    super.key,
  });

  final DateTime day;

  /// The routine times on this day's timeline.
  final Set<RoutineTimeKey> timelineKeys;
  final bool isToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final dayTasks = ref.watch(tasksOfDayProvider(day));
    final loose = dayTasks.where((task) {
      final key = task.timeKey == null
          ? null
          : RoutineTimeKey.tryParse(task.timeKey!);
      return key == null || !timelineKeys.contains(key);
    }).toList();
    final overdue = isToday
        ? ref.watch(overdueTasksProvider)
        : const <PlanTask>[];
    if (loose.isEmpty && overdue.isEmpty) return const SizedBox.shrink();
    final today = ref.watch(todayDateProvider);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: PremiumCard(
        accent: tokens.primaryAccent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.task_alt_rounded,
                  color: tokens.primaryAccent,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    isToday ? l10n.goalsTodayTasks : l10n.goalsDayTasks,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isToday)
                  IconButton(
                    tooltip: l10n.goalsNewTask,
                    icon: Icon(
                      Icons.add_rounded,
                      color: tokens.primaryAccent,
                    ),
                    onPressed: () => showTaskEditorSheet(context, day: day),
                  ),
              ],
            ),
            for (final task in loose)
              GoalTaskTile(task: task, canTick: isToday),
            if (overdue.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.goalsOverdueTasks,
                style: textTheme.labelLarge?.copyWith(
                  color: tokens.warningColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final task in overdue)
                GoalTaskTile(
                  task: task,
                  showDay: true,
                  trailing: TextButton(
                    onPressed: () => ref
                        .read(goalsRepositoryProvider)
                        .moveTaskToDay(task.id, today),
                    child: Text(l10n.goalsMoveToToday),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The tasks of [day] at routine time [timeKey], shown under that time on
/// the timeline. Nothing when there are none.
class TimeTasksList extends ConsumerWidget {
  const TimeTasksList({
    required this.day,
    required this.timeKey,
    required this.canTick,
    super.key,
  });

  final DateTime day;
  final RoutineTimeKey timeKey;
  final bool canTick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final tasks = ref
        .watch(tasksOfDayProvider(day))
        .where((task) => task.timeKey == timeKey.value)
        .toList();
    if (tasks.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.lg,
        top: AppSpacing.xs,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: BorderSide(color: tokens.borderColor, width: 2),
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final task in tasks)
                GoalTaskTile(task: task, showTime: false, canTick: canTick),
            ],
          ),
        ),
      ),
    );
  }
}
