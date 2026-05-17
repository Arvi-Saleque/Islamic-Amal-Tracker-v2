part of '../../stats_screen.dart';

class StatsCalendarHeader extends StatelessWidget {
  const StatsCalendarHeader({
    required this.visibleMonth,
    required this.onPreviousMonth,
    required this.onNextMonth,
    super.key,
  });

  final DateTime visibleMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        PremiumCircleIconButton(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Previous month',
          color: tokens.reportsAccent,
          onPressed: onPreviousMonth,
        ),
        Expanded(
          child: Text(
            _monthLabel(visibleMonth),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        PremiumCircleIconButton(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Next month',
          color: tokens.reportsAccent,
          onPressed: onNextMonth,
        ),
      ],
    );
  }
}
