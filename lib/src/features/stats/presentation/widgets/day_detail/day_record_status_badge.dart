part of '../../stats_screen.dart';

enum DayRecordStatus { completed, partial, missed, notMarked, empty }

class DayRecordStatusBadge extends StatelessWidget {
  const DayRecordStatusBadge({required this.status, super.key});

  final DayRecordStatus status;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = switch (status) {
      DayRecordStatus.completed => tokens.successColor,
      DayRecordStatus.partial => tokens.warningColor,
      DayRecordStatus.missed => tokens.dangerColor,
      DayRecordStatus.notMarked => tokens.textMuted,
      DayRecordStatus.empty => tokens.textMuted,
    };
    final label = switch (status) {
      DayRecordStatus.completed => 'Completed',
      DayRecordStatus.partial => 'Partial',
      DayRecordStatus.missed => 'Missed',
      DayRecordStatus.notMarked => 'Not marked',
      DayRecordStatus.empty => 'Empty',
    };

    return PremiumMetricChip(label: label, accent: accent);
  }
}
