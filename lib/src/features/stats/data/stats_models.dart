class CalendarDaySummary {
  const CalendarDaySummary({
    required this.date,
    required this.overallProgress,
    required this.completedCount,
    required this.targetCount,
    required this.partialCount,
    required this.missedCount,
    required this.notMarkedCount,
    required this.prayerCompletedCount,
    required this.prayerTargetCount,
    required this.prayerScore,
    required this.amalCompletedCount,
    required this.amalTargetCount,
    required this.dhikrCompletedTotal,
    required this.dhikrTargetTotal,
    required this.dhikrAverageProgress,
    required this.readingCompletedTotal,
    required this.readingTargetTotal,
    required this.readingCompletedPlanCount,
    required this.readingTotalPlanCount,
    required this.readingAverageProgress,
    required this.reflectionPositiveCount,
    required this.reflectionTotalCount,
    required this.kazaCompletedCount,
    required this.hasAnyActivity,
    required this.hasAnyRecord,
    required this.hasPrivateReflection,
    this.prayerFardCompletedRakats = 0,
    this.prayerFardTargetRakats = 0,
    this.prayerSunnahCompletedRakats = 0,
    this.prayerSunnahTargetRakats = 0,
    this.prayerJamaatCount = 0,
    this.prayerAloneCount = 0,
    this.prayerLateKazaCount = 0,
    this.prayerMissedCount = 0,
    this.correctionCompletedCount = 0,
    this.correctionTargetCount = 0,
  });

  final DateTime date;
  final double overallProgress;
  final int completedCount;
  final int targetCount;
  final int partialCount;
  final int missedCount;
  final int notMarkedCount;
  final int prayerCompletedCount;
  final int prayerTargetCount;
  final double prayerScore;
  final int amalCompletedCount;
  final int amalTargetCount;
  final int dhikrCompletedTotal;
  final int dhikrTargetTotal;
  final double dhikrAverageProgress;
  final double readingCompletedTotal;
  final double readingTargetTotal;
  final int readingCompletedPlanCount;
  final int readingTotalPlanCount;
  final double readingAverageProgress;
  final int reflectionPositiveCount;
  final int reflectionTotalCount;
  final int kazaCompletedCount;
  final bool hasAnyActivity;
  final bool hasAnyRecord;
  final bool hasPrivateReflection;
  final int prayerFardCompletedRakats;
  final int prayerFardTargetRakats;
  final int prayerSunnahCompletedRakats;
  final int prayerSunnahTargetRakats;
  final int prayerJamaatCount;
  final int prayerAloneCount;
  final int prayerLateKazaCount;
  final int prayerMissedCount;
  final int correctionCompletedCount;
  final int correctionTargetCount;

  int get progressPercent => (overallProgress * 100).round();
  bool get isPerfectDay =>
      hasAnyActivity && targetCount > 0 && overallProgress >= 1;
  bool get isEmptyDay => !hasAnyRecord;
  bool get isPartialDay => hasAnyRecord && !isPerfectDay;
  String get formattedProgressLabel => '$progressPercent%';
}

class DayDetailReport {
  const DayDetailReport({
    required this.date,
    required this.summary,
    required this.prayers,
    required this.amals,
    required this.dhikrs,
    required this.readings,
    required this.reflections,
    required this.kazaLogs,
  });

  final DateTime date;
  final DayOverallSummary summary;
  final List<DayPrayerRecord> prayers;
  final List<DayAmalRecord> amals;
  final List<DayDhikrRecord> dhikrs;
  final List<DayReadingRecord> readings;
  final List<DayReflectionRecord> reflections;
  final List<DayKazaRecord> kazaLogs;
}

class DayOverallSummary {
  const DayOverallSummary({
    required this.overallProgress,
    required this.completedCount,
    required this.targetCount,
    required this.partialCount,
    required this.missedCount,
    required this.notMarkedCount,
    required this.statusCode,
  });

  final double overallProgress;
  final int completedCount;
  final int targetCount;
  final int partialCount;
  final int missedCount;
  final int notMarkedCount;
  final String statusCode;

  int get progressPercent => (overallProgress * 100).round();
  bool get isPerfectDay => targetCount > 0 && overallProgress >= 1;
  bool get isEmptyDay =>
      targetCount == 0 && completedCount == 0 && partialCount == 0;
  bool get isPartialDay => !isEmptyDay && !isPerfectDay;
  String get formattedProgressLabel => '$progressPercent%';
}

class DayPrayerRecord {
  const DayPrayerRecord({
    required this.prayerName,
    required this.displayNameKey,
    required this.fardStatus,
    required this.punctualityStatus,
    required this.jamaatStatus,
    required this.sunnahBeforeStatus,
    required this.sunnahAfterStatus,
    required this.witrStatus,
    required this.isJumuah,
    required this.jumuahStatus,
    required this.note,
    required this.loggedAt,
    required this.completedAt,
  });

  final String prayerName;
  final String displayNameKey;
  final String fardStatus;
  final String punctualityStatus;
  final String jamaatStatus;
  final String? sunnahBeforeStatus;
  final String? sunnahAfterStatus;
  final String? witrStatus;
  final bool isJumuah;
  final String? jumuahStatus;
  final String? note;
  final DateTime? loggedAt;
  final DateTime? completedAt;
}

class DayAmalRecord {
  const DayAmalRecord({
    required this.trackerItemId,
    required this.title,
    required this.categoryName,
    required this.iconKey,
    required this.colorToken,
    required this.trackerType,
    required this.completedValue,
    required this.targetValue,
    required this.unit,
    required this.isCompleted,
    required this.isPartial,
    required this.progress,
    required this.note,
    required this.loggedAt,
    required this.completedAt,
  });

  final String trackerItemId;
  final String title;
  final String? categoryName;
  final String? iconKey;
  final String? colorToken;
  final String trackerType;
  final double completedValue;
  final double? targetValue;
  final String? unit;
  final bool isCompleted;
  final bool isPartial;
  final double progress;
  final String? note;
  final DateTime? loggedAt;
  final DateTime? completedAt;

  int get progressPercent => (progress * 100).round();
  String get formattedProgressLabel => '$progressPercent%';
}

class DayDhikrRecord {
  const DayDhikrRecord({
    required this.trackerItemId,
    required this.title,
    required this.categoryName,
    required this.iconKey,
    required this.colorToken,
    required this.completedCount,
    required this.targetCount,
    required this.sessionCount,
    required this.progress,
    required this.isCompleted,
    required this.isPartial,
    required this.unit,
    required this.loggedAt,
    required this.completedAt,
  });

  final String trackerItemId;
  final String title;
  final String? categoryName;
  final String? iconKey;
  final String? colorToken;
  final int completedCount;
  final int? targetCount;
  final int sessionCount;
  final double progress;
  final bool isCompleted;
  final bool isPartial;
  final String unit;
  final DateTime? loggedAt;
  final DateTime? completedAt;

  int get progressPercent => (progress * 100).round();
  String get formattedProgressLabel => '$progressPercent%';
}

class DayReadingRecord {
  const DayReadingRecord({
    required this.trackerItemId,
    required this.title,
    required this.categoryName,
    required this.iconKey,
    required this.colorToken,
    required this.completedValue,
    required this.targetValue,
    required this.unit,
    required this.pagesRead,
    required this.minutesRead,
    required this.progress,
    required this.isCompleted,
    required this.isPartial,
    required this.note,
    required this.loggedAt,
    required this.completedAt,
  });

  final String trackerItemId;
  final String title;
  final String? categoryName;
  final String? iconKey;
  final String? colorToken;
  final double completedValue;
  final double? targetValue;
  final String? unit;
  final int? pagesRead;
  final int? minutesRead;
  final double progress;
  final bool isCompleted;
  final bool isPartial;
  final String? note;
  final DateTime? loggedAt;
  final DateTime? completedAt;

  int get progressPercent => (progress * 100).round();
  String get formattedProgressLabel => '$progressPercent%';
}

class DayReflectionRecord {
  const DayReflectionRecord({
    required this.trackerItemId,
    required this.title,
    required this.categoryName,
    required this.iconKey,
    required this.colorToken,
    required this.status,
    required this.intensity,
    required this.resistanceCount,
    required this.isPositive,
    required this.isPrivate,
    required this.note,
    required this.loggedAt,
    required this.completedAt,
    this.reflectionType = 'daily_reflection',
    this.correctionStatus,
  });

  final String trackerItemId;
  final String title;
  final String? categoryName;
  final String? iconKey;
  final String? colorToken;
  final String status;
  final int? intensity;
  final int? resistanceCount;
  final bool isPositive;
  final bool isPrivate;
  final String? note;
  final DateTime? loggedAt;
  final DateTime? completedAt;
  final String reflectionType;
  final String? correctionStatus;

  /// A self-correction is shown with the day but not scored: writing down a
  /// mistake must not lower the day (the user's decision, 2026-11-27).
  bool get countsInDayScore => reflectionType != 'self_correction';
}

extension DayReflectionScore on Iterable<DayReflectionRecord> {
  /// The records that count in the day's score and totals.
  List<DayReflectionRecord> get scored => [
    for (final record in this)
      if (record.countsInDayScore) record,
  ];
}

class DayKazaRecord {
  const DayKazaRecord({
    required this.prayerName,
    required this.completedCount,
    required this.targetCount,
    required this.note,
    required this.loggedAt,
  });

  final String prayerName;
  final int completedCount;
  final int? targetCount;
  final String? note;
  final DateTime? loggedAt;
}

class PeriodStatsReport {
  const PeriodStatsReport({
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.overallProgress,
    required this.activeDays,
    required this.totalDays,
    required this.completedCount,
    required this.targetCount,
    required this.partialCount,
    required this.missedCount,
    required this.currentStreak,
    required this.bestStreak,
    required this.sectionProgress,
    required this.hasMeaningfulStatsData,
    this.prayerFardCompletedRakats = 0,
    this.prayerFardTargetRakats = 0,
    this.prayerSunnahCompletedRakats = 0,
    this.prayerSunnahTargetRakats = 0,
    this.prayerJamaatCount = 0,
    this.prayerAloneCount = 0,
    this.prayerLateKazaCount = 0,
    this.prayerMissedCount = 0,
    this.correctionCompletedCount = 0,
    this.correctionTargetCount = 0,
  });

  final DateTime startDate;
  final DateTime endDate;
  final List<CalendarDaySummary> days;
  final double overallProgress;
  final int activeDays;
  final int totalDays;
  final int completedCount;
  final int targetCount;
  final int partialCount;
  final int missedCount;
  final int currentStreak;
  final int bestStreak;
  final Map<String, double> sectionProgress;
  final bool hasMeaningfulStatsData;
  final int prayerFardCompletedRakats;
  final int prayerFardTargetRakats;
  final int prayerSunnahCompletedRakats;
  final int prayerSunnahTargetRakats;
  final int prayerJamaatCount;
  final int prayerAloneCount;
  final int prayerLateKazaCount;
  final int prayerMissedCount;
  final int correctionCompletedCount;
  final int correctionTargetCount;

  /// This report with [streak] as the current streak.
  PeriodStatsReport copyWithCurrentStreak(int streak) => PeriodStatsReport(
    startDate: startDate,
    endDate: endDate,
    days: days,
    overallProgress: overallProgress,
    activeDays: activeDays,
    totalDays: totalDays,
    completedCount: completedCount,
    targetCount: targetCount,
    partialCount: partialCount,
    missedCount: missedCount,
    currentStreak: streak,
    // The best streak is never shorter than the one running now (the day
    // view showed "best 0" next to a running streak).
    bestStreak: streak > bestStreak ? streak : bestStreak,
    sectionProgress: sectionProgress,
    hasMeaningfulStatsData: hasMeaningfulStatsData,
    prayerFardCompletedRakats: prayerFardCompletedRakats,
    prayerFardTargetRakats: prayerFardTargetRakats,
    prayerSunnahCompletedRakats: prayerSunnahCompletedRakats,
    prayerSunnahTargetRakats: prayerSunnahTargetRakats,
    prayerJamaatCount: prayerJamaatCount,
    prayerAloneCount: prayerAloneCount,
    prayerLateKazaCount: prayerLateKazaCount,
    prayerMissedCount: prayerMissedCount,
    correctionCompletedCount: correctionCompletedCount,
    correctionTargetCount: correctionTargetCount,
  );

  int get progressPercent => (overallProgress * 100).round();
  bool get isEmptyDay => activeDays == 0;
  bool get isPerfectDay => targetCount > 0 && overallProgress >= 1;
  bool get isPartialDay => !isEmptyDay && !isPerfectDay;
  String get formattedProgressLabel => '$progressPercent%';
}
