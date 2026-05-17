part of '../stats_screen.dart';

class StatsScreenHeader extends StatelessWidget {
  const StatsScreenHeader({required this.onTodayPressed, super.key});

  final VoidCallback onTodayPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumScreenHeader(
      title: 'Stats & Progress',
      subtitle: 'A calm view of your daily rhythm and steady worship habits.',
      icon: Icons.query_stats_rounded,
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
