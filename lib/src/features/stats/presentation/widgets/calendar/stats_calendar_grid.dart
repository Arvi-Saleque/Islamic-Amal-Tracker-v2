part of '../../stats_screen.dart';

class StatsCalendarGrid extends StatelessWidget {
  const StatsCalendarGrid({
    required this.visibleMonth,
    required this.selectedDate,
    required this.days,
    required this.onSelected,
    super.key,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final List<CalendarDaySummary> days;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _WeekdayHeader(),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: DateTime.daysPerWeek,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
          ),
          itemCount: days.length,
          itemBuilder: (context, index) {
            final summary = days[index];
            return StatsCalendarDayCell(
              summary: summary,
              inCurrentMonth: summary.date.month == visibleMonth.month,
              selected: _isSameDay(summary.date, selectedDate),
              onTap: () => onSelected(summary.date),
            );
          },
        ),
      ],
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final monday = DateTime(2024);

    return Row(
      children: [
        for (var index = 0; index < DateTime.daysPerWeek; index++)
          Expanded(
            child: Text(
              _weekdayShort(monday.add(Duration(days: index)), l10n),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.textMuted,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }
}
