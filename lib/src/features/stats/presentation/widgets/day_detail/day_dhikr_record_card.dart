part of '../../stats_screen.dart';

class DayDhikrRecordCard extends StatelessWidget {
  const DayDhikrRecordCard({required this.record, super.key});

  final DayDhikrRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DayGenericRecordCard(
      title: record.title,
      targetLabel: record.targetCount == null
          ? 'Open target'
          : '${record.targetCount} ${record.unit}',
      completedLabel: '${record.completedCount} ${record.unit}',
      progress: record.progress,
      status: _progressStatus(
        isCompleted: record.isCompleted,
        isPartial: record.isPartial,
        loggedAt: record.loggedAt,
      ),
      accent: tokens.dhikrAccent,
    );
  }
}
