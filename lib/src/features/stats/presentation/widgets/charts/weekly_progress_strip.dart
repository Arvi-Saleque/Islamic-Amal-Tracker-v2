part of '../../stats_screen.dart';

class WeeklyProgressStrip extends StatelessWidget {
  const WeeklyProgressStrip({required this.days, super.key});

  final List<CalendarDaySummary> days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final visibleDays = days.take(DateTime.daysPerWeek).toList();

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          for (final day in visibleDays)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: _DayStripBar(day: day),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayStripBar extends StatelessWidget {
  const _DayStripBar({required this.day});

  final CalendarDaySummary day;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = _dayAccent(tokens, day);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 64,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: day.overallProgress.clamp(0.08, 1.0),
              widthFactor: 0.68,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: day.hasAnyRecord ? 0.72 : 0.18,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          day.date.day.toString(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
