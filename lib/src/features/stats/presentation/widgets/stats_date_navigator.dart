part of '../stats_screen.dart';

class StatsDateNavigator extends StatelessWidget {
  const StatsDateNavigator({
    required this.report,
    required this.mode,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final PeriodStatsReport report;
  final StatsViewMode mode;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final sectionStats = statsSectionStats(context, report.days);

    return Column(
      children: [
        PremiumCard(
          accent: tokens.reportsAccent,
          child: Stack(
            children: [
              PositionedDirectional(
                bottom: -24,
                end: -16,
                child: Icon(
                  Icons.spa_rounded,
                  color: tokens.reportsAccent.withValues(alpha: 0.05),
                  size: 112,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PremiumCircleIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Previous',
                        color: tokens.reportsAccent,
                        onPressed: onPrevious,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              _periodTitle(mode, report),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _periodSubtitle(mode),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: tokens.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      PremiumCircleIconButton(
                        icon: Icons.chevron_right_rounded,
                        tooltip: 'Next',
                        color: tokens.reportsAccent,
                        onPressed: onNext,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      StatsProgressRing(
                        progress: report.overallProgress,
                        accent: tokens.reportsAccent,
                        label: '${report.progressPercent}%',
                        caption:
                            '${report.completedCount}/${report.targetCount}',
                        size: 86,
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatsInsightCard(
                              message: _encouragementFor(
                                report.overallProgress,
                              ),
                              icon: Icons.favorite_border_rounded,
                              accent: tokens.reportsAccent,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            PremiumProgressBar(
                              progress: report.overallProgress,
                              accent: tokens.reportsAccent,
                              height: 12,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StatsMetricStrip(
                    metrics: [
                      PremiumMetricChip(
                        icon: Icons.local_fire_department_outlined,
                        label: 'Current streak',
                        value: report.currentStreak.toString(),
                        accent: tokens.warningColor,
                      ),
                      PremiumMetricChip(
                        icon: Icons.emoji_events_outlined,
                        label: 'Best streak',
                        value: report.bestStreak.toString(),
                        accent: tokens.successColor,
                      ),
                      PremiumMetricChip(
                        icon: Icons.calendar_today_outlined,
                        label: 'Active days',
                        value: '${report.activeDays}/${report.totalDays}',
                        accent: tokens.infoColor,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (mode == StatsViewMode.weekly)
          WeeklyProgressStrip(days: report.days),
        if (mode == StatsViewMode.monthly)
          MonthlyActivityStrip(days: report.days),
        if (mode == StatsViewMode.weekly || mode == StatsViewMode.monthly)
          const SizedBox(height: AppSpacing.lg),
        SectionProgressBreakdown(stats: sectionStats),
      ],
    );
  }
}
