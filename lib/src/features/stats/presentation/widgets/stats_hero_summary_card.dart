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
    if (mode == StatsViewMode.month) {
      return _buildMonthlyHeroCard(context);
    }
    return _buildTodayHeroCard(context);
  }

  Widget _buildTodayHeroCard(BuildContext context) {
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
                            fontWeight: FontWeight.w700,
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
                    label: AppTimeFormatter.localizeDigits(
                      '${report.progressPercent}%',
                      l10n.localeName,
                    ),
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
                    value: AppTimeFormatter.localizeDigits(
                      '${report.completedCount}/${report.targetCount}',
                      l10n.localeName,
                    ),
                    accent: tokens.successColor,
                  ),
                  StatsSoftMetricTile(
                    icon: Icons.local_fire_department_rounded,
                    label: l10n.statsCurrentStreak,
                    value: AppTimeFormatter.localizeDigits(
                      l10n.statsDaysCount(report.currentStreak),
                      l10n.localeName,
                    ),
                    accent: tokens.warningColor,
                  ),
                  StatsSoftMetricTile(
                    icon: Icons.emoji_events_rounded,
                    label: l10n.statsBestStreak,
                    value: AppTimeFormatter.localizeDigits(
                      l10n.statsDaysCount(report.bestStreak),
                      l10n.localeName,
                    ),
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

  Widget _buildMonthlyHeroCard(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: tokens.primaryAccent,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.statsHeroMonthTitle, // "Monthly Progress"
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              StatsProgressRing(
                progress: report.overallProgress,
                accent: tokens.primaryAccent,
                label: AppTimeFormatter.localizeDigits(
                  '${report.progressPercent}%',
                  l10n.localeName,
                ),
                caption: l10n.statsCompletedLowercase,
                size: 80,
              ),
              _buildMainDivider(tokens),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _buildMetricTile(
                          icon: Icons.track_changes,
                          value: AppTimeFormatter.localizeDigits(
                            '${report.completedCount}/${report.targetCount}',
                            l10n.localeName,
                          ),
                          label: l10n.statsCompleted,
                          tokens: tokens,
                          textTheme: textTheme,
                        ),
                        _buildVerticalDivider(tokens),
                        _buildMetricTile(
                          icon: Icons.local_fire_department_rounded,
                          value: AppTimeFormatter.localizeDigits(
                            l10n.statsDaysCount(report.currentStreak),
                            l10n.localeName,
                          ),
                          label: l10n.statsCurrentStreak,
                          tokens: tokens,
                          textTheme: textTheme,
                        ),
                      ],
                    ),
                    _buildHorizontalDivider(tokens),
                    Row(
                      children: [
                        _buildMetricTile(
                          icon: Icons.emoji_events_rounded,
                          value: AppTimeFormatter.localizeDigits(
                            l10n.statsDaysCount(report.bestStreak),
                            l10n.localeName,
                          ),
                          label: l10n.statsBestStreak,
                          tokens: tokens,
                          textTheme: textTheme,
                        ),
                        _buildVerticalDivider(tokens),
                        _buildMetricTile(
                          icon: Icons.calendar_month_rounded,
                          value: AppTimeFormatter.localizeDigits(
                            '${report.activeDays}/${report.totalDays}',
                            l10n.localeName,
                          ),
                          label: l10n.activeDays,
                          tokens: tokens,
                          textTheme: textTheme,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String value,
    required String label,
    required AppThemeTokens tokens,
    required TextTheme textTheme,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: tokens.primaryAccent, size: 15),
              const SizedBox(width: AppSpacing.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainDivider(AppThemeTokens tokens) {
    return Container(
      width: 1,
      height: 80,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      color: tokens.dividerColor.withValues(alpha: 0.15),
    );
  }

  Widget _buildVerticalDivider(AppThemeTokens tokens) {
    return Container(
      width: 1,
      height: 24,
      color: tokens.dividerColor.withValues(alpha: 0.12),
    );
  }

  Widget _buildHorizontalDivider(AppThemeTokens tokens) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      color: tokens.dividerColor.withValues(alpha: 0.12),
    );
  }
}
