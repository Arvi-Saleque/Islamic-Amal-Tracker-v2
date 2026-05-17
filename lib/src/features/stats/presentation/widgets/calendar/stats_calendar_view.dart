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
  final AsyncValue<List<CalendarDaySummary>> days;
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
          days.when(
            loading: () => const StatsInlineLoading(),
            error: (error, _) => StatsInlineError(message: error.toString()),
            data: (summaries) => StatsCalendarGrid(
              visibleMonth: visibleMonth,
              selectedDate: selectedDate,
              days: summaries,
              onSelected: onSelected,
            ),
          ),
        ],
      ),
    );
  }
}
