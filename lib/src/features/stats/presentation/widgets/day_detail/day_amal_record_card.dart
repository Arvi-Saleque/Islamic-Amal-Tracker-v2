part of '../../stats_screen.dart';

class DayAmalRecordCard extends StatelessWidget {
  const DayAmalRecordCard({required this.record, super.key});

  final DayAmalRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DayGenericRecordCard(
      title: record.title,
      targetLabel: _targetLabel(record.targetValue, record.unit),
      completedLabel: _completedValueLabel(
        record.completedValue,
        record.unit,
        record.isCompleted,
        fallbackUnit: 'done',
      ),
      progress: record.progress,
      status: _progressStatus(
        isCompleted: record.isCompleted,
        isPartial: record.isPartial,
        loggedAt: record.loggedAt,
      ),
      accent: tokens.amalAccent,
    );
  }
}
