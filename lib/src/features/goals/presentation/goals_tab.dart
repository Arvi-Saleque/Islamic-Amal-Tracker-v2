import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../domain/goal_rules.dart';
import 'goal_text.dart';
import 'providers/goals_providers.dart';
import 'providers/weekly_review_providers.dart';
import 'sheets/goal_editor_sheet.dart';
import 'sheets/goal_template_sheet.dart';
import 'sheets/task_editor_sheet.dart';
import 'sheets/weekly_review_hub_sheet.dart';
import 'sheets/weekly_review_sheet.dart';
import 'widgets/goal_widgets.dart';
import 'widgets/weekly_review_card.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import '../../routines/presentation/routine_tabs_showcase.dart';

/// How many days ahead "Coming up" lists tasks.
const _upcomingDays = 14;

/// The routine page's Goals tab: goals with their progress, tasks without
/// a day or goal, the coming days' tasks and reached goals.
class GoalsTab extends ConsumerStatefulWidget {
  const GoalsTab({super.key});

  @override
  ConsumerState<GoalsTab> createState() => _GoalsTabState();
}

class _GoalsTabState extends ConsumerState<GoalsTab> {
  bool _showReached = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPendingReview());
  }

  /// A tap on the weekly review notification opens the review here.
  void _openPendingReview() {
    if (!mounted || !ref.read(weeklyReviewOpenPendingProvider)) return;
    ref.read(weeklyReviewOpenPendingProvider.notifier).clear();
    showWeeklyReviewSheet(context, ref.read(currentReviewWeekProvider));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(weeklyReviewOpenPendingProvider, (_, pending) {
      if (pending) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _openPendingReview(),
        );
      }
    });
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final today = ref.watch(todayDateProvider);
    final goalsAsync = ref.watch(goalsProvider);
    final goals = goalsAsync.value ?? const <Goal>[];
    final tasks = ref.watch(planTasksProvider).value ?? const <PlanTask>[];
    final focusIds = ref.watch(focusGoalIdsProvider);
    final focus = [
      for (final id in focusIds) ...goals.where((g) => g.id == id),
    ];
    final active = goals
        .where((g) => g.completedAt == null && !focusIds.contains(g.id))
        .toList();
    final reached = goals.where((g) => g.completedAt != null).toList()
      ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
    final loose = sortedTasks(
      tasks.where(
        (t) => t.goalId == null && taskBucket(t, today) == TaskBucket.noDate,
      ),
    );
    final upcoming = sortedTasks(
      tasks.where((t) {
        if (taskBucket(t, today) != TaskBucket.upcoming) return false;
        return goalDaysLeft(t.day, today)! <= _upcomingDays;
      }),
    );

    final actions = showcaseStepTarget(
      config: RoutineGoalsShowcase.config(context),
      key: RoutineGoalsShowcase.actionsKey,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          PremiumPillButton(
            label: l10n.goalsNewGoal,
            leadingIcon: Icons.flag_rounded,
            accentColor: tokens.primaryAccent,
            onPressed: () => showGoalEditorSheet(context),
          ),
          PremiumPillButton(
            label: l10n.goalsTemplates,
            leadingIcon: Icons.dashboard_customize_rounded,
            accentColor: tokens.primaryAccent,
            onPressed: () => showGoalTemplateSheet(context),
          ),
          PremiumPillButton(
            label: l10n.goalsNewTask,
            leadingIcon: Icons.add_task_rounded,
            accentColor: tokens.primaryAccent,
            onPressed: () => showTaskEditorSheet(context),
          ),
          PremiumPillButton(
            label: l10n.weeklyReviewButton,
            leadingIcon: Icons.fact_check_rounded,
            accentColor: tokens.primaryAccent,
            onPressed: () => showWeeklyReviewHubSheet(context),
          ),
        ],
      ),
    );

    if (goalsAsync.isLoading && goals.isEmpty) {
      return PremiumLoadingCard(accentColor: tokens.primaryAccent);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        actions,
        const SizedBox(height: AppSpacing.lg),
        const WeeklyReviewCard(),
        if (focus.isEmpty && active.isEmpty && reached.isEmpty && tasks.isEmpty)
          PremiumEmptyState(
            icon: Icons.flag_outlined,
            title: l10n.goalsEmptyTitle,
            body: l10n.goalsEmptyBody,
            accentColor: tokens.primaryAccent,
            action: PremiumPillButton(
              label: l10n.goalsTemplates,
              leadingIcon: Icons.dashboard_customize_rounded,
              accentColor: tokens.primaryAccent,
              onPressed: () => showGoalTemplateSheet(context),
            ),
          ),
        if (focus.isNotEmpty) ...[
          PremiumSectionTitle(label: l10n.weeklyReviewFocusSection),
          const SizedBox(height: AppSpacing.sm),
          for (final goal in focus) ...[
            GoalCard(goal: goal),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
        if (active.isNotEmpty) ...[
          PremiumSectionTitle(label: l10n.goalsSectionActive),
          const SizedBox(height: AppSpacing.sm),
          for (final goal in active) ...[
            GoalCard(goal: goal),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
        if (upcoming.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          PremiumSectionTitle(label: l10n.goalsSectionUpcoming),
          const SizedBox(height: AppSpacing.xs),
          for (final task in upcoming) GoalTaskTile(task: task, showDay: true),
        ],
        if (loose.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          PremiumSectionTitle(label: l10n.goalsSectionNoDate),
          const SizedBox(height: AppSpacing.xs),
          for (final task in loose) GoalTaskTile(task: task),
        ],
        if (reached.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => setState(() => _showReached = !_showReached),
              icon: Icon(
                _showReached
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              label: Text(
                l10n.goalsSectionReached(goalDigits(l10n, reached.length)),
              ),
            ),
          ),
          if (_showReached)
            for (final goal in reached) ...[
              GoalCard(goal: goal),
              const SizedBox(height: AppSpacing.md),
            ],
        ],
      ],
    );
  }
}
