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
    final l10n = AppLocalizations.of(context);

    return Row(
      children: [
        PremiumCircleIconButton(
          icon: Icons.chevron_left_rounded,
          tooltip: l10n.statsPreviousMonth,
          color: tokens.reportsAccent,
          onPressed: onPreviousMonth,
        ),
        Expanded(
          child: Text(
            _monthLabel(visibleMonth, l10n),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        PremiumCircleIconButton(
          icon: Icons.chevron_right_rounded,
          tooltip: l10n.statsNextMonth,
          color: tokens.reportsAccent,
          onPressed: onNextMonth,
        ),
      ],
    );
  }
}
