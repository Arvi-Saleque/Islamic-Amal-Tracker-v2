import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../goals/presentation/providers/goals_providers.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../../routines/presentation/providers/routine_focus_provider.dart';
import '../../../routines/presentation/providers/routine_progress_provider.dart';
import '../planner_visuals.dart';
import '../providers/day_planner_providers.dart';
import 'planner_now_card.dart';

/// Home's "now running" card: today's running routine time, or the next
/// one. Takes no space when today has nothing left (or no times at all).
class HomePlannerCard extends ConsumerWidget {
  const HomePlannerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayDateProvider);
    final view = ref.watch(routineDayViewProvider(today)).value;
    if (view == null) return const SizedBox.shrink();

    final now = plannerMinuteNow(
      ref.watch(minuteTickerProvider),
      view.timezone,
    );
    final running = view.plan.blockAt(now);
    final next = view.plan.nextAfter(now);
    final block = running ?? next;
    if (block == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final timeKey = view.timeOf(block)?.key;
    final summary = timeKey == null
        ? null
        // The day the time belongs to (the day before for a time carried
        // over past midnight, routine review #7).
        : ref
              .watch(routineProgressForDayProvider(block.statusDay))
              .value?[timeKey];

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: PlannerNowCard(
        block: block,
        look: plannerCategoryLook(l10n, tokens, custom, block.rule.category),
        nowMinute: now,
        next: running == null ? null : next,
        tasksDone: summary?.completedCount ?? 0,
        tasksTotal: summary?.totalCount ?? 0,
        // Opens today's routine page scrolled to this time.
        onTap: () {
          ref.read(plannerSelectedDayProvider.notifier).show(null);
          ref.read(routinePageTabProvider.notifier).show(RoutinePageTab.today);
          ref.read(routineFocusRequestProvider.notifier).request(block.rule.id);
          context.go('/routines');
        },
      ),
    );
  }
}
