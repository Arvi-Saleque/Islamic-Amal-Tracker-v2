part of 'day_detail_repository.dart';

DayOverallSummary _buildOverallSummary({
  required List<DayPrayerRecord> prayers,
  required List<DayAmalRecord> amals,
  required List<DayDhikrRecord> dhikrs,
  required List<DayReadingRecord> readings,
  required List<DayReflectionRecord> reflections,
  required List<DayKazaRecord> kazaLogs,
}) {
  final prayerCompleted = prayers.where(_isPrayerCompleted).length;
  final amalCompleted = amals.where((record) => record.isCompleted).length;
  final dhikrCompleted = dhikrs.where((record) => record.isCompleted).length;
  final readingCompleted = readings
      .where((record) => record.isCompleted)
      .length;
  final reflectionPositive = reflections
      .where((record) => record.isPositive)
      .length;
  final kazaCompleted = kazaLogs.fold<int>(
    0,
    (sum, record) => sum + record.completedCount,
  );
  final completed =
      prayerCompleted +
      amalCompleted +
      dhikrCompleted +
      readingCompleted +
      reflectionPositive +
      kazaCompleted;
  final target =
      prayers.length +
      amals.length +
      dhikrs.length +
      readings.length +
      reflections.length;
  final partial =
      amals.where((record) => record.isPartial).length +
      dhikrs.where((record) => record.isPartial).length +
      readings.where((record) => record.isPartial).length;
  final missed = prayers.where(_isPrayerMissed).length;
  final notMarked =
      prayers.where(_isPrayerNotMarked).length +
      amals.where((record) => !record.isCompleted && !record.isPartial).length +
      dhikrs
          .where((record) => !record.isCompleted && !record.isPartial)
          .length +
      readings
          .where((record) => !record.isCompleted && !record.isPartial)
          .length +
      reflections
          .where((record) => record.status == GunahStatus.notMarked.value)
          .length;
  final progress = target <= 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);

  return DayOverallSummary(
    overallProgress: progress,
    completedCount: completed,
    targetCount: target,
    partialCount: partial,
    missedCount: missed,
    notMarkedCount: notMarked,
    statusCode: _statusCode(progress, target, partial, missed),
  );
}

bool _isPrayerCompleted(DayPrayerRecord record) {
  if (record.isJumuah) {
    return record.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        record.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value ||
        record.jumuahStatus == JumuahStatus.excused.value;
  }
  return record.fardStatus == FardStatus.prayed.value ||
      record.fardStatus == FardStatus.kaza.value ||
      record.fardStatus == FardStatus.excused.value;
}

bool _isPrayerMissed(DayPrayerRecord record) {
  return record.isJumuah
      ? record.jumuahStatus == JumuahStatus.missed.value
      : record.fardStatus == FardStatus.missed.value;
}

bool _isPrayerNotMarked(DayPrayerRecord record) {
  return record.isJumuah
      ? record.jumuahStatus == JumuahStatus.notMarked.value
      : record.fardStatus == FardStatus.notMarked.value;
}

String _statusCode(double progress, int target, int partial, int missed) {
  if (target == 0) return 'empty';
  if (progress >= 1) return 'completed';
  if (missed > 0) return 'missed';
  if (partial > 0 || progress > 0) return 'partial';
  return 'not_marked';
}
