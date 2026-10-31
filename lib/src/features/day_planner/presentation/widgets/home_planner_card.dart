import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../../routine_times/routine_times_providers.dart';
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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: PlannerNowCard(
        block: block,
        look: plannerCategoryLook(l10n, tokens, custom, block.rule.category),
        nowMinute: now,
        next: running == null ? null : next,
        onTap: () => context.go('/routines'),
      ),
    );
  }
}
