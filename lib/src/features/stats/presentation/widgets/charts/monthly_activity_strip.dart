part of '../../stats_screen.dart';

class MonthlyActivityStrip extends StatelessWidget {
  const MonthlyActivityStrip({required this.days, super.key});

  final List<CalendarDaySummary> days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final monthDays = days.where(
      (day) => day.date.month == days.first.date.month,
    );
    final activity = monthDays.take(31).toList();

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final day in activity)
            _ActivityDot(summary: day, accent: _dayAccent(tokens, day)),
        ],
      ),
    );
  }
}

class _ActivityDot extends StatelessWidget {
  const _ActivityDot({required this.summary, required this.accent});

  final CalendarDaySummary summary;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final size = summary.hasAnyRecord ? 12.0 : 9.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: summary.hasAnyRecord ? 0.68 : 0.16),
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
    );
  }
}
