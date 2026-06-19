part of '../../stats_screen.dart';

class WeeklyHighlightsCard extends StatelessWidget {
  const WeeklyHighlightsCard({required this.days, super.key});

  final List<CalendarDaySummary> days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    if (days.isEmpty || !days.any((d) => d.hasAnyActivity)) {
      return const SizedBox.shrink();
    }

    final activeDays = days.where((d) => d.hasAnyActivity).toList();

    // Find best day
    final bestDay = activeDays.reduce(
      (a, b) => a.overallProgress >= b.overallProgress ? a : b,
    );

    // Find weakest day (only if it has less than 60% progress)
    final weakestDay = days.reduce(
      (a, b) => a.overallProgress <= b.overallProgress ? a : b,
    );
    final showWeakest = weakestDay.overallProgress < 0.6;

    final bestDayName = intl.DateFormat(
      'EEEE',
      l10n.localeName,
    ).format(bestDay.date);
    final weakestDayName = intl.DateFormat(
      'EEEE',
      l10n.localeName,
    ).format(weakestDay.date);

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.statsWeeklyHighsLows,
            style: textTheme.labelMedium?.copyWith(
              color: tokens.reportsAccent,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _HighlightItem(
                  title: l10n.statsHighlightBestDay,
                  dayName: bestDayName,
                  percent: AppTimeFormatter.localizeDigits(
                    '${(bestDay.overallProgress * 100).round()}%',
                    l10n.localeName,
                  ),
                  accent: tokens.successColor,
                  icon: Icons.star_rounded,
                ),
              ),
              if (showWeakest) ...[
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _HighlightItem(
                    title: l10n.statsHighlightWeakestDay,
                    dayName: weakestDayName,
                    percent: AppTimeFormatter.localizeDigits(
                      '${(weakestDay.overallProgress * 100).round()}%',
                      l10n.localeName,
                    ),
                    accent: tokens.warningColor,
                    icon: Icons.trending_down_rounded,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _HighlightItem extends StatelessWidget {
  const _HighlightItem({
    required this.title,
    required this.dayName,
    required this.percent,
    required this.accent,
    required this.icon,
  });

  final String title;
  final String dayName;
  final String percent;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accent.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: accent),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              dayName,
              style: textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              percent,
              style: textTheme.bodySmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
