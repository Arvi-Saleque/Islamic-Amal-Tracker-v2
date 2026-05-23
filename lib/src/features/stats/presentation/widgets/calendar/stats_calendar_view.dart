part of '../../stats_screen.dart';

class StatsCalendarView extends StatelessWidget {
  const StatsCalendarView({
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
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.reportsAccent,
      child: Column(
        children: [
          const StatsCalendarLegend(),
          const SizedBox(height: AppSpacing.md),
          StatsCalendarGrid(
            visibleMonth: visibleMonth,
            selectedDate: selectedDate,
            days: days,
            onSelected: onSelected,
          ),
        ],
      ),
    );
  }
}
