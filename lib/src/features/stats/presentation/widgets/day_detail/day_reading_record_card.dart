part of '../../stats_screen.dart';

class DayReadingRecordCard extends StatelessWidget {
  const DayReadingRecordCard({required this.record, super.key});

  final DayReadingRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DayGenericRecordCard(
      title: record.title,
      targetLabel: _targetLabel(record.targetValue, record.unit),
      completedLabel: _numberWithUnit(record.completedValue, record.unit),
      progress: record.progress,
      status: _progressStatus(
        isCompleted: record.isCompleted,
        isPartial: record.isPartial,
        loggedAt: record.loggedAt,
      ),
      accent: tokens.readingAccent,
    );
  }
}
