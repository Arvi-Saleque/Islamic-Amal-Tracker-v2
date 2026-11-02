import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../domain/day_plan.dart';
import '../planner_visuals.dart';

/// The routine time running now (with a progress bar and what comes after
/// it), or, when nothing runs, the next one of the day. Used on the routine
/// page and Home.
class PlannerNowCard extends StatelessWidget {
  const PlannerNowCard({
    required this.block,
    required this.look,
    required this.nowMinute,
    this.next,
    this.onTap,
    this.tasksDone = 0,
    this.tasksTotal = 0,
    super.key,
  });

  /// Running at [nowMinute] or starting later today.
  final PlannedBlock block;
  final PlannerCategoryLook look;

  /// Minutes after 00:00 on the prayer location's clock.
  final int nowMinute;

  /// Shown under a running block.
  final PlannedBlock? next;
  final VoidCallback? onTap;

  /// Today's items of a running time: "3 to do" / "All done" under the
  /// title, so the card reads as a routine (not the prayer's time left).
  /// Nothing is shown when [tasksTotal] is 0.
  final int tasksDone;
  final int tasksTotal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    final span = block.span;
    final running = span.contains(nowMinute);
    final total = span.durationMinutes;
    final progress = total <= 0
        ? 0.0
        : ((nowMinute - span.start) / total).clamp(0.0, 1.0);
    final upcoming = next;

    return PremiumCard(
      accent: look.color,
      glow: running,
      selected: running,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(icon: look.icon, accent: look.color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      running ? l10n.plannerNowRunning : l10n.plannerNextBlock,
                      style: textTheme.labelMedium?.copyWith(
                        color: look.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      routineBlockTitle(l10n, block.rule),
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (running && tasksTotal > 0)
                      Text(
                        tasksDone >= tasksTotal
                            ? l10n.plannerTasksDone
                            : l10n.plannerTasksLeft(
                                AppTimeFormatter.localizeDigits(
                                  '${tasksTotal - tasksDone}',
                                  locale,
                                ),
                              ),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    if (!running)
                      Text(
                        '${plannerClock(span.start, locale)} – '
                        '${plannerClock(span.end, locale)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                running
                    ? l10n.plannerLeft(
                        plannerDuration(l10n, span.end - nowMinute),
                      )
                    : l10n.plannerStartsIn(
                        plannerDuration(l10n, span.start - nowMinute),
                      ),
                style: textTheme.labelLarge?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (running) ...[
            const SizedBox(height: AppSpacing.md),
            PremiumProgressBar(progress: progress, color: look.color),
          ],
          if (running && upcoming != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.plannerThenAt(
                routineBlockTitle(l10n, upcoming.rule),
                plannerClock(upcoming.span.start, locale),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
