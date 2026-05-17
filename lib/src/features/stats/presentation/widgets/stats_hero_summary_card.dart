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
                      _heroTitle(mode, l10n),
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _heroSubtitle(mode, report),
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        height: AppLineHeights.normal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _heroMessage(mode, report),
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
                          label: 'Completed',
                          value:
                              '${report.completedCount}/${report.targetCount}',
                          accent: tokens.successColor,
                        ),
                        StatsSoftMetricTile(
                          icon: Icons.local_fire_department_outlined,
                          label: 'Current',
                          value: report.currentStreak.toString(),
                          accent: tokens.warningColor,
                        ),
                        StatsSoftMetricTile(
                          icon: Icons.emoji_events_outlined,
                          label: 'Best',
                          value: report.bestStreak.toString(),
                          accent: tokens.infoColor,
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
                caption: 'completed',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
