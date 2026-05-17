part of '../../stats_screen.dart';

class DayPrayerRecordCard extends StatelessWidget {
  const DayPrayerRecordCard({required this.record, super.key});

  final DayPrayerRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isJumuah = record.isJumuah;
    final status = isJumuah ? record.jumuahStatus : record.fardStatus;
    final completed = _isPrayerCompleted(record);
    final missed = _isPrayerMissed(record);

    return DayGenericRecordCard(
      title: _titleCase(record.prayerName),
      targetLabel: isJumuah ? 'Jumuah prayer' : 'Fard prayer',
      completedLabel: _statusText(status),
      progress: completed ? 1 : 0,
      status: completed
          ? DayRecordStatus.completed
          : missed
          ? DayRecordStatus.missed
          : record.loggedAt == null
          ? DayRecordStatus.notMarked
          : DayRecordStatus.partial,
      accent: tokens.prayerAccent,
    );
  }
}
