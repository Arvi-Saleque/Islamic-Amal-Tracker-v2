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

  final completed =
      prayerCompleted +
      amalCompleted +
      dhikrCompleted +
      readingCompleted +
      reflectionPositive;
  final target =
      prayers.length +
      amals.length +
      dhikrs.length +
      readings.length +
      reflections.length;

  double prayerScore = 0.0;
  for (final record in prayers) {
    if (_isPrayerCompleted(record)) {
      if (record.isJumuah) {
        prayerScore += 1.0;
      } else if (record.fardStatus == FardStatus.kaza.value) {
        prayerScore += 0.3;
      } else if (record.jamaatStatus == JamaatStatus.alone.value) {
        prayerScore += 0.5;
      } else {
        prayerScore += 1.0;
      }
    }
  }

  // Module-balanced overall progress
  final double? prayerProgress = prayers.isEmpty
      ? null
      : (prayerScore / prayers.length).clamp(0.0, 1.0);
  final double? amalProgress = amals.isEmpty
      ? null
      : (amalCompleted / amals.length).clamp(0.0, 1.0);

  final dhikrCompletedTotal = dhikrs.fold<int>(
    0,
    (sum, record) => sum + record.completedCount,
  );
  final dhikrTargetTotal = dhikrs.fold<int>(
    0,
    (sum, record) => sum + (record.targetCount ?? 0),
  );
  final double? dhikrProgress = dhikrs.isEmpty
      ? null
      : (dhikrTargetTotal > 0
            ? (dhikrCompletedTotal / dhikrTargetTotal).clamp(0.0, 1.0)
            : (dhikrCompleted / dhikrs.length).clamp(0.0, 1.0));

  double readingTotalProgress = 0.0;
  for (final record in readings) {
    readingTotalProgress += record.progress;
  }
  final double? readingProgress = readings.isEmpty
      ? null
      : (readingTotalProgress / readings.length).clamp(0.0, 1.0);

  final double? reflectionProgress = reflections.isEmpty
      ? null
      : (reflectionPositive / reflections.length).clamp(0.0, 1.0);

  final activeProgresses = <double>[
    ...?prayerProgress == null ? null : [prayerProgress],
    ...?amalProgress == null ? null : [amalProgress],
    ...?dhikrProgress == null ? null : [dhikrProgress],
    ...?readingProgress == null ? null : [readingProgress],
    ...?reflectionProgress == null ? null : [reflectionProgress],
  ];

  final progress = activeProgresses.isEmpty
      ? 0.0
      : activeProgresses.reduce((sum, p) => sum + p) / activeProgresses.length;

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
        record.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value;
  }
  return record.fardStatus == FardStatus.prayed.value ||
      record.fardStatus == FardStatus.kaza.value;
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
