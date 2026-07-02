part of '../../stats_screen.dart';

class DayRecordProgressBar extends StatelessWidget {
  const DayRecordProgressBar({
    required this.progress,
    required this.accent,
    super.key,
  });

  final double progress;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final localeName = AppLocalizations.of(context).localeName;
    return Row(
      children: [
        Expanded(
          child: PremiumProgressBar(progress: progress, accent: accent),
        ),
        const SizedBox(width: AppSpacing.md),
        MiniValuePill(
          label: localizeStatsDigits(
            '${(progress * 100).round()}%',
            localeName,
          ),
          icon: Icons.bolt_rounded,
          accent: accent,
        ),
      ],
    );
  }
}
