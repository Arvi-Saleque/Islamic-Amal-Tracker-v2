import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../day_planner/presentation/planner_visuals.dart';
import '../../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../data/goals_repository.dart';
import '../../domain/goal_rules.dart';
import '../goal_text.dart';
import '../providers/goals_providers.dart';
import '../../../focus/domain/focus_timer.dart';
import '../../../focus/presentation/focus_start_sheet.dart';
import '../../../focus/presentation/focus_widgets.dart';
import '../sheets/goal_detail_sheet.dart';
import '../sheets/task_editor_sheet.dart';

/// One task with a tick. Tapping the row opens the task editor.
class GoalTaskTile extends ConsumerWidget {
  const GoalTaskTile({
    required this.task,
    super.key,
    this.showGoal = true,
    this.showDay = false,
    this.showTime = true,
    this.canTick = true,
    this.trailing,
  });

  final PlanTask task;
  final bool showGoal;
  final bool showDay;
  final bool showTime;

  /// False on another day of the routine page (view-only).
  final bool canTick;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final goal = task.goalId == null
        ? null
        : ref.watch(goalsByIdProvider)[task.goalId];
    final done = task.doneAt != null;

    final parts = <String>[
      if (showGoal && goal != null) goal.title,
      if (showDay && task.day != null) goalDayLabel(context, task.day!, today),
      if (showTime)
        if (task.timeKey case final String raw)
          if (RoutineTimeKey.tryParse(raw) case final RoutineTimeKey key)
            ?routineTimeKeyName(
              l10n,
              key,
              ref.watch(routineTimesForPickersProvider),
            ),
      if (task.estimateMinutes case final int minutes)
        plannerDuration(l10n, minutes),
    ];

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => showTaskEditorSheet(context, initial: task),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            PremiumTimelineCheck(
              isCompleted: done,
              size: 26,
              accent: tokens.primaryAccent,
              onTap: canTick
                  ? () => ref
                        .read(goalsRepositoryProvider)
                        .setTaskDone(task.id, !done)
                  : null,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: textTheme.bodyMedium?.copyWith(
                      color: done ? tokens.textMuted : tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (parts.isNotEmpty)
                    Text(
                      parts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            trailing ??
                (canTick && !done
                    ? FocusPlayButton(
                        onPressed: () => showFocusStartSheet(
                          context,
                          link: FocusLink(
                            label: task.title,
                            category: goal?.category ?? task.category,
                            goalId: task.goalId,
                            taskId: task.id,
                            timeKey: task.timeKey,
                          ),
                        ),
                      )
                    : const SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}

/// A goal on the Goals tab: category, title, how far, the target date and
/// the next open task. Tapping opens the goal.
class GoalCard extends ConsumerWidget {
  const GoalCard({required this.goal, super.key});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final milestones = ref.watch(milestonesByGoalProvider)[goal.id] ?? const [];
    final tasks = ref.watch(tasksByGoalProvider)[goal.id] ?? const [];
    final progress = goalProgress(milestones: milestones, tasks: tasks);
    final reached = goal.completedAt != null;
    final look = goal.category == null
        ? null
        : plannerCategoryLook(l10n, tokens, custom, goal.category!);
    final due = reached ? null : goalDueLabel(l10n, goal.targetDate, today);
    final late = goalIsOverdue(goal, today);
    final next = sortedTasks(tasks.where((t) => t.doneAt == null)).firstOrNull;
    final accent = look?.color ?? tokens.primaryAccent;

    return PremiumCard(
      accent: accent,
      onTap: () => showGoalDetailSheet(context, goalId: goal.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                reached
                    ? Icons.emoji_events_rounded
                    : (look?.icon ?? Icons.flag_rounded),
                color: accent,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  goal.title,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (due != null)
                Text(
                  due,
                  style: textTheme.bodySmall?.copyWith(
                    color: late ? tokens.dangerColor : tokens.textSecondary,
                    fontWeight: late ? FontWeight.w700 : null,
                  ),
                ),
            ],
          ),
          if (progress.ratio case final double ratio) ...[
            const SizedBox(height: AppSpacing.sm),
            PremiumProgressBar(progress: ratio, color: accent, height: 6),
            const SizedBox(height: AppSpacing.xs),
            Text(
              progress.fromMilestones
                  ? l10n.goalsStepsProgress(
                      goalDigits(l10n, progress.done),
                      goalDigits(l10n, progress.total),
                    )
                  : l10n.goalsTasksProgress(
                      goalDigits(l10n, progress.done),
                      goalDigits(l10n, progress.total),
                    ),
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ],
          if (!reached && next != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.goalsNextTask(next.title),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: tokens.textPrimary),
            ),
          ],
        ],
      ),
    );
  }
}
