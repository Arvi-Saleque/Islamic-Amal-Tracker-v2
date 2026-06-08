part of '../../stats_screen.dart';

class MonthlyActivityStrip extends StatelessWidget {
  const MonthlyActivityStrip({required this.days, super.key});

  final List<CalendarDaySummary> days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final monthDays = days.isEmpty
        ? <CalendarDaySummary>[]
        : days
              .where((day) => day.date.month == days.first.date.month)
              .take(31)
              .toList();

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.statsDailyActivity,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: tokens.reportsAccent,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: tokens.reportsAccent.withValues(alpha: 0.7),
                  size: AppIconSizes.md,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: tokens.cardBackground,
                      title: Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: tokens.reportsAccent),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            l10n.statsActivityInfoTitle,
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      content: Text(
                        l10n.statsActivityInfoContent,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          height: AppLineHeights.normal,
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(
                            l10n.done,
                            style: TextStyle(
                              color: tokens.reportsAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.sm,
            children: [
              for (final day in monthDays)
                _ActivityDot(summary: day, accent: _dayAccent(tokens, day)),
            ],
          ),
          if (monthDays.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    alignment: WrapAlignment.end,
                    children: [
                      _ActivityLegendDot(
                        color: tokens.textMuted.withValues(alpha: 0.15),
                        label: l10n.statsNone,
                      ),
                      _ActivityLegendDot(
                        color: tokens.reportsAccent.withValues(alpha: 0.25),
                        label: l10n.statsLegendBad,
                      ),
                      _ActivityLegendDot(
                        color: tokens.reportsAccent.withValues(alpha: 0.48),
                        label: l10n.statsLegendGood,
                      ),
                      _ActivityLegendDot(
                        color: tokens.reportsAccent.withValues(alpha: 0.72),
                        label: l10n.statsLegendBetter,
                      ),
                      _ActivityLegendDot(
                        color: tokens.reportsAccent,
                        border: Border.all(
                          color: tokens.warningColor.withValues(alpha: 0.7),
                          width: 1.0,
                        ),
                        label: l10n.statsLegendBest,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ActivityDot extends StatelessWidget {
  const _ActivityDot({required this.summary, required this.accent});

  final CalendarDaySummary summary;
  final Color accent;

  bool get _isToday {
    final now = DateTime.now();
    return summary.date.year == now.year &&
        summary.date.month == now.month &&
        summary.date.day == now.day;
  }

  bool get _isFuture {
    final today = AppDateUtils.dateOnly(DateTime.now());
    return summary.date.isAfter(today);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isToday = _isToday;
    final isFuture = _isFuture;
    final size = isFuture
        ? 9.0
        : (summary.overallProgress > 0.84
              ? 14.0
              : (summary.hasAnyRecord ? 12.0 : 9.0));
    final dotColor = isFuture ? tokens.progressTrack.withValues(alpha: 0.08) : accent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dotColor,
        borderRadius: BorderRadius.circular(AppRadius.badge),
        border: isToday
            ? Border.all(color: tokens.reportsAccent, width: 1.5)
            : (!isFuture && summary.overallProgress > 0.84
                  ? Border.all(
                      color: tokens.warningColor.withValues(alpha: 0.7),
                      width: 1.0,
                    )
                  : null),
        boxShadow: isToday
            ? [
                BoxShadow(
                  color: tokens.reportsAccent.withValues(alpha: 0.35),
                  blurRadius: 5,
                ),
              ]
            : (!isFuture && summary.overallProgress > 0.84
                  ? [
                      BoxShadow(
                        color: tokens.warningColor.withValues(alpha: 0.25),
                        blurRadius: 6,
                      ),
                    ]
                  : null),
      ),
    );
  }
}

class _ActivityLegendDot extends StatelessWidget {
  const _ActivityLegendDot({
    required this.color,
    required this.label,
    this.border,
  });

  final Color color;
  final String label;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.badge),
            border: border,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: tokens.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
