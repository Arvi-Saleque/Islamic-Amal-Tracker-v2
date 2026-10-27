part of '../../stats_screen.dart';

enum DayRecordStatus { completed, partial, missed, notMarked, excused, empty }

class DayRecordStatusBadge extends StatelessWidget {
  const DayRecordStatusBadge({required this.status, super.key});

  final DayRecordStatus status;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final accent = switch (status) {
      DayRecordStatus.completed => tokens.successColor,
      DayRecordStatus.partial => tokens.warningColor,
      DayRecordStatus.missed => tokens.dangerColor,
      DayRecordStatus.notMarked => tokens.textMuted,
      DayRecordStatus.excused => tokens.textMuted,
      DayRecordStatus.empty => tokens.textMuted,
    };
    final label = switch (status) {
      DayRecordStatus.completed => l10n.statsCompleted,
      DayRecordStatus.partial => l10n.statsPartial,
      DayRecordStatus.missed => l10n.statsMissed,
      DayRecordStatus.notMarked => l10n.statsNotMarked,
      DayRecordStatus.excused => l10n.excused,
      DayRecordStatus.empty => l10n.statsEmpty,
    };

    return PremiumMetricChip(label: label, accent: accent);
  }
}
