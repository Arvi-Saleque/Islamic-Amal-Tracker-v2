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
      subtitle: l10n.statsHeaderSubtitle(dateLabel),
      icon: Icons.analytics_rounded,
      accent: tokens.reportsAccent,
      trailing: PremiumCircleIconButton(
        icon: Icons.today_rounded,
        tooltip: l10n.goToToday,
        color: tokens.reportsAccent,
        onPressed: onTodayPressed,
      ),
    );
  }
}
