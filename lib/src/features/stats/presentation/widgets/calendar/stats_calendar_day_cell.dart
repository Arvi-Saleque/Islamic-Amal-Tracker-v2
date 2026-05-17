part of '../../stats_screen.dart';

class StatsCalendarDayCell extends StatelessWidget {
  const StatsCalendarDayCell({
    required this.summary,
    required this.inCurrentMonth,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final CalendarDaySummary summary;
  final bool inCurrentMonth;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = _dayAccent(tokens, summary);
    final textTheme = Theme.of(context).textTheme;
    final heatAlpha = _calendarHeatAlpha(summary);

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.18)
                : Color.alphaBlend(
                    accent.withValues(alpha: heatAlpha),
                    tokens.cardBackgroundSoft.withValues(
                      alpha: inCurrentMonth ? 0.86 : 0.36,
                    ),
                  ),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected
                  ? accent
                  : accent.withValues(
                      alpha: summary.hasAnyRecord ? 0.26 : 0.08,
                    ),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                summary.date.day.toString(),
                style: textTheme.labelLarge?.copyWith(
                  color: inCurrentMonth ? tokens.textPrimary : tokens.textMuted,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                width: 18,
                height: 5,
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: summary.hasAnyRecord ? 0.72 : 0.18,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _dayAccent(AppThemeTokens tokens, CalendarDaySummary summary) {
  if (summary.isPerfectDay) return tokens.successColor;
  if (summary.missedCount > 0) return tokens.dangerColor;
  if (summary.partialCount > 0 || summary.hasAnyActivity) {
    return tokens.warningColor;
  }
  if (summary.hasAnyRecord) return tokens.infoColor;
  return tokens.textMuted;
}

double _calendarHeatAlpha(CalendarDaySummary summary) {
  if (!summary.hasAnyRecord) return 0.02;
  if (summary.isPerfectDay) return 0.22;
  if (summary.missedCount > 0) return 0.14;
  if (summary.partialCount > 0 || summary.hasAnyActivity) return 0.18;
  return 0.1;
}
