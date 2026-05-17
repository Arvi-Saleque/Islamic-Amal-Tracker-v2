part of '../stats_screen.dart';

class StatsScreenHeader extends StatelessWidget {
  const StatsScreenHeader({
    required this.dateLabel,
    required this.onTodayPressed,
    super.key,
  });

  final String dateLabel;
  final VoidCallback onTodayPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return PremiumScreenHeader(
      title: l10n.statsLabel,
      subtitle:
          'Track your prayer, amal, dhikr, reading and reflection journey · $dateLabel',
      icon: Icons.analytics_rounded,
      accent: tokens.reportsAccent,
      trailing: PremiumCircleIconButton(
        icon: Icons.today_rounded,
        tooltip: 'Today',
        color: tokens.reportsAccent,
        onPressed: onTodayPressed,
      ),
    );
  }
}
