part of '../stats_screen.dart';

class StatsHeroSummaryCard extends StatelessWidget {
  const StatsHeroSummaryCard({required this.report, super.key});

  final PeriodStatsReport report;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: tokens.reportsAccent,
      glow: true,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -28,
            end: -18,
            child: Icon(
              Icons.mosque_rounded,
              size: 132,
              color: tokens.reportsAccent.withValues(alpha: 0.05),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                      "Today's progress",
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _dateLabel(report.startDate),
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        height: AppLineHeights.normal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _encouragementFor(report.overallProgress),
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        height: AppLineHeights.normal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    StatsMetricStrip(
                      metrics: [
                        StatsSoftMetricTile(
                          icon: Icons.done_all_rounded,
                          label: 'Done',
                          value: report.completedCount.toString(),
                          accent: tokens.successColor,
                        ),
                        StatsSoftMetricTile(
                          icon: Icons.spa_outlined,
                          label: 'Partial',
                          value: report.partialCount.toString(),
                          accent: tokens.warningColor,
                        ),
                        StatsSoftMetricTile(
                          icon: Icons.nights_stay_outlined,
                          label: 'Open',
                          value: (report.targetCount - report.completedCount)
                              .clamp(0, report.targetCount)
                              .toString(),
                          accent: tokens.textMuted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              StatsProgressRing(
                progress: report.overallProgress,
                accent: tokens.reportsAccent,
                label: '${report.progressPercent}%',
                caption: '${report.completedCount}/${report.targetCount}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
