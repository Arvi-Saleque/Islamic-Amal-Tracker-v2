part of '../stats_screen.dart';

class StatsHeroSummaryCard extends StatelessWidget {
  const StatsHeroSummaryCard({
    required this.report,
    required this.mode,
    super.key,
  });

  final PeriodStatsReport report;
  final StatsViewMode mode;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: tokens.reportsAccent,
      glow: true,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -24,
            end: -14,
            child: Icon(
              Icons.mosque_rounded,
              size: 140,
              color: tokens.reportsAccent.withValues(alpha: 0.04),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PremiumRoundIconBadge(
                          icon: Icons.auto_graph_rounded,
                          accent: tokens.reportsAccent,
                          size: AppIconSizes.summary,
                          iconSize: AppIconSizes.lg,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          _heroTitle(mode, l10n),
                          style: textTheme.headlineSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _heroSubtitle(mode, report, l10n),
                          style: textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                            height: AppLineHeights.normal,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _heroMessage(mode, report, l10n),
                          style: textTheme.titleSmall?.copyWith(
                            color: tokens.reportsAccent,
                            fontWeight: FontWeight.w700,
                            height: AppLineHeights.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  StatsProgressRing(
                    progress: report.overallProgress,
                    accent: tokens.reportsAccent,
                    label: '${report.progressPercent}%',
                    caption: l10n.statsCompletedLowercase,
                    size: 116,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                height: 1,
                color: tokens.reportsAccent.withValues(alpha: 0.12),
              ),
              const SizedBox(height: AppSpacing.md),
              StatsMetricStrip(
                metrics: [
                  StatsSoftMetricTile(
                    icon: Icons.done_all_rounded,
                    label: l10n.statsCompleted,
                    value: '${report.completedCount}/${report.targetCount}',
                    accent: tokens.successColor,
                  ),
                  StatsSoftMetricTile(
                    icon: Icons.local_fire_department_rounded,
                    label: l10n.statsCurrentStreak,
                    value: l10n.statsDaysCount(report.currentStreak),
                    accent: tokens.warningColor,
                  ),
                  StatsSoftMetricTile(
                    icon: Icons.emoji_events_rounded,
                    label: l10n.statsBestStreak,
                    value: l10n.statsDaysCount(report.bestStreak),
                    accent: tokens.reportsAccent,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class StatsWeeklyHeroCard extends StatelessWidget {
  const StatsWeeklyHeroCard({
    required this.report,
    required this.mode,
    super.key,
  });

  final PeriodStatsReport report;
  final StatsViewMode mode;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final visibleDays = report.days.take(DateTime.daysPerWeek).toList();

    return PremiumCard(
      accent: tokens.reportsAccent,
      glow: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -24,
            end: -14,
            child: Icon(
              Icons.date_range_rounded,
              size: 140,
              color: tokens.reportsAccent.withValues(alpha: 0.04),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PremiumRoundIconBadge(
                          icon: Icons.calendar_month_rounded,
                          accent: tokens.reportsAccent,
                          size: AppIconSizes.summary,
                          iconSize: AppIconSizes.lg,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          _heroTitle(mode, l10n),
                          style: textTheme.headlineSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _heroSubtitle(mode, report, l10n),
                          style: textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                            height: AppLineHeights.normal,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _heroMessage(mode, report, l10n),
                          style: textTheme.titleSmall?.copyWith(
                            color: tokens.reportsAccent,
                            fontWeight: FontWeight.w700,
                            height: AppLineHeights.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  StatsProgressRing(
                    progress: report.overallProgress,
                    accent: tokens.reportsAccent,
                    label: '${report.progressPercent}%',
                    caption: l10n.statsCompletedLowercase,
                    size: 116,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                height: 1,
                color: tokens.reportsAccent.withValues(alpha: 0.12),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  for (var i = 0; i < visibleDays.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        child: _DayStripBar(
                          day: visibleDays[i],
                          dayLetter: _weekdayShort(visibleDays[i].date, l10n),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

