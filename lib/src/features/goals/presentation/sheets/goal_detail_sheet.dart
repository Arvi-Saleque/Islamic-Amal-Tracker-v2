import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../day_planner/presentation/planner_visuals.dart';
import '../../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../data/goals_repository.dart';
import '../../domain/goal_rules.dart';
import '../goal_text.dart';
import '../providers/goals_providers.dart';
import '../widgets/goal_widgets.dart';
import '../../../focus/domain/focus_timer.dart';
import '../../../focus/presentation/focus_start_sheet.dart';
import 'goal_editor_sheet.dart';
import 'task_editor_sheet.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// Opens one goal: how far it is, its steps and its tasks.
Future<void> showGoalDetailSheet(
  BuildContext context, {
  required String goalId,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => GoalDetailSheet(goalId: goalId),
  );
}

class GoalDetailSheet extends ConsumerStatefulWidget {
  const GoalDetailSheet({required this.goalId, super.key});

  final String goalId;

  @override
  ConsumerState<GoalDetailSheet> createState() => _GoalDetailSheetState();
}

class _GoalDetailSheetState extends ConsumerState<GoalDetailSheet> {
  bool _showDone = false;

  Future<void> _delete(Goal goal, int taskCount) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(goalsRepositoryProvider);
    if (taskCount == 0) {
      final confirmed = await showPremiumConfirmDialog(
        context: context,
        title: l10n.goalsDeleteTitle,
        content: l10n.goalsDeleteBodyNoTasks,
        cancelText: l10n.cancel,
        confirmText: l10n.delete,
      );
      if (confirmed != true || !mounted) return;
      await repository.deleteGoal(goal.id, withTasks: false);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final choice = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.goalsDeleteTitle),
        content: Text(l10n.goalsDeleteBody(goalDigits(l10n, taskCount))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.goalsDeleteKeepTasks),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.goalsDeleteWithTasks),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    await repository.deleteGoal(goal.id, withTasks: choice);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final goal = ref.watch(goalsByIdProvider)[widget.goalId];
    if (goal == null) {
      // Deleted (here or by sync) while open.
      return const SizedBox(height: 120);
    }
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final milestones = ref.watch(milestonesByGoalProvider)[goal.id] ?? const [];
    final tasks = sortedTasks(
      ref.watch(tasksByGoalProvider)[goal.id] ?? const <PlanTask>[],
    );
    final open = tasks.where((t) => t.doneAt == null).toList();
    final done = tasks.where((t) => t.doneAt != null).toList();
    final progress = goalProgress(milestones: milestones, tasks: tasks);
    final reached = goal.completedAt != null;
    final look = goal.category == null
        ? null
        : plannerCategoryLook(l10n, tokens, custom, goal.category!);
    final accent = look?.color ?? tokens.primaryAccent;
    final due = reached ? null : goalDueLabel(l10n, goal.targetDate, today);
    final late = goalIsOverdue(goal, today);
    final repository = ref.read(goalsRepositoryProvider);

    final details = <String>[
      ?look?.name,
      if (goal.targetDate case final DateTime date)
        MaterialLocalizations.of(context).formatMediumDate(date),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                reached
                    ? Icons.emoji_events_rounded
                    : (look?.icon ?? Icons.flag_rounded),
                color: accent,
                size: 28,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  goal.title,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!reached)
                IconButton(
                  tooltip: l10n.focusStartFocus,
                  icon: Icon(Icons.timer_outlined, color: accent),
                  onPressed: () => showFocusStartSheet(
                    context,
                    link: FocusLink(
                      label: goal.title,
                      category: goal.category,
                      goalId: goal.id,
                    ),
                  ),
                ),
              IconButton(
                tooltip: l10n.goalsEdit,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showGoalEditorSheet(context, initial: goal),
              ),
            ],
          ),
          if (details.isNotEmpty || due != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: details.join(' · ')),
                  if (due != null) ...[
                    if (details.isNotEmpty) const TextSpan(text: ' · '),
                    TextSpan(
                      text: due,
                      style: TextStyle(
                        color: late ? tokens.dangerColor : null,
                        fontWeight: late ? FontWeight.w700 : null,
                      ),
                    ),
                  ],
                ],
              ),
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ],
          if (progress.ratio case final double ratio) ...[
            const SizedBox(height: AppSpacing.md),
            PremiumProgressBar(progress: ratio, color: accent, height: 8),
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
          if (goal.note case final String note) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              note,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ],
          if (milestones.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            PremiumSectionTitle(label: l10n.goalsMilestonesTitle),
            const SizedBox(height: AppSpacing.sm),
            for (final milestone in milestones)
              _MilestoneRow(
                milestone: milestone,
                taskCount: tasks
                    .where((t) => t.milestoneId == milestone.id)
                    .length,
                onToggle: () => repository.setMilestoneDone(
                  milestone.id,
                  milestone.doneAt == null,
                ),
                onAddTask: () => showTaskEditorSheet(
                  context,
                  goalId: goal.id,
                  milestoneId: milestone.id,
                  noDayByDefault: true,
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.lg),
          PremiumSectionTitle(
            label: l10n.goalsTasks,
            trailing: TextButton.icon(
              onPressed: () => showTaskEditorSheet(
                context,
                goalId: goal.id,
                noDayByDefault: true,
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.goalsNewTask),
            ),
          ),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                l10n.goalsNoTasksYet,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ),
          for (final task in open)
            GoalTaskTile(task: task, showGoal: false, showDay: true),
          if (done.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() => _showDone = !_showDone),
                icon: Icon(
                  _showDone
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                ),
                label: Text(l10n.goalsDoneTasks(goalDigits(l10n, done.length))),
              ),
            ),
          if (_showDone)
            for (final task in done)
              GoalTaskTile(task: task, showGoal: false, showDay: true),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: () => repository.setGoalReached(goal.id, !reached),
            icon: Icon(
              reached ? Icons.replay_rounded : Icons.emoji_events_outlined,
            ),
            label: Text(reached ? l10n.goalsReopen : l10n.goalsMarkReached),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: TextButton.icon(
              onPressed: () => _delete(goal, tasks.length),
              icon: Icon(
                Icons.delete_outline_rounded,
                color: tokens.dangerColor,
              ),
              label: Text(
                l10n.delete,
                style: TextStyle(color: tokens.dangerColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.milestone,
    required this.taskCount,
    required this.onToggle,
    required this.onAddTask,
  });

  final GoalMilestone milestone;
  final int taskCount;
  final VoidCallback onToggle;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final done = milestone.doneAt != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          PremiumTimelineCheck(
            isCompleted: done,
            size: 26,
            accent: tokens.primaryAccent,
            onTap: onToggle,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  milestone.title,
                  style: textTheme.bodyMedium?.copyWith(
                    color: done ? tokens.textMuted : tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (taskCount > 0)
                  Text(
                    l10n.goalsStepTaskCount(goalDigits(l10n, taskCount)),
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.goalsNewTask,
            icon: Icon(Icons.add_task_rounded, color: tokens.textSecondary),
            onPressed: onAddTask,
          ),
        ],
      ),
    );
  }
}
