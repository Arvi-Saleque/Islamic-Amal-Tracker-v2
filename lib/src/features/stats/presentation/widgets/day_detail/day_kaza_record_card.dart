part of '../../stats_screen.dart';

class DayKazaRecordCard extends StatelessWidget {
  const DayKazaRecordCard({required this.record, super.key});

  final DayKazaRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DayGenericRecordCard(
      title: _titleCase(record.prayerName),
      targetLabel: record.targetCount == null
          ? 'No daily target'
          : '${record.targetCount} prayers',
      completedLabel: '${record.completedCount} prayers',
      progress: record.targetCount == null || record.targetCount! <= 0
          ? (record.completedCount > 0 ? 1 : 0)
          : (record.completedCount / record.targetCount!).clamp(0.0, 1.0),
      status: record.completedCount > 0
          ? DayRecordStatus.completed
          : DayRecordStatus.empty,
      accent: tokens.warningColor,
    );
  }
}
