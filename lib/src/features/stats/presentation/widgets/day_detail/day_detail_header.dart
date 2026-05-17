part of '../../stats_screen.dart';

class DayDetailHeader extends StatelessWidget {
  const DayDetailHeader({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        PremiumRoundIconBadge(
          icon: Icons.event_available_outlined,
          accent: tokens.reportsAccent,
          size: AppIconSizes.action,
          iconSize: AppIconSizes.md,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            _dateLabel(date),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}
