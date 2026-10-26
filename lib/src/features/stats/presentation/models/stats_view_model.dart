part of '../stats_screen.dart';

class StatsViewModel {
  const StatsViewModel({
    required this.ownerName,
    required this.isPartnerView,
    required this.period,
    required this.report,
    this.todaySummary,
    this.weeklySummary,
    this.monthlySummary,
    required this.prayerStats,
    required this.amalStats,
    required this.dhikrStats,
    required this.readingStats,
    required this.chartData,
    required this.streaks,
    this.lastUpdatedAt,
  });

  factory StatsViewModel.local({
    required StatsViewMode period,
    required PeriodStatsReport report,
  }) {
    return StatsViewModel(
      ownerName: 'Me',
      isPartnerView: false,
      period: period,
      report: report,
      todaySummary: period == StatsViewMode.today ? report : null,
      weeklySummary: period == StatsViewMode.week ? report : null,
      monthlySummary: period == StatsViewMode.month ? report : null,
      prayerStats: _sectionPayload(report, 'prayer'),
      amalStats: _sectionPayload(report, 'daily_amal'),
      dhikrStats: _sectionPayload(report, 'dhikr'),
      readingStats: _sectionPayload(report, 'reading'),
      chartData: report.days,
      streaks: {'current': report.currentStreak, 'best': report.bestStreak},
    );
  }

  factory StatsViewModel.partner({
    required partner.PartnerStatsSnapshot snapshot,
    required StatsViewMode period,
  }) {
    final report = _reportFromPartnerPayload(
      snapshot.payloadJson,
      period,
      snapshot.summaryDate,
    );
    final displayName = snapshot.partnerDisplayName?.trim().isNotEmpty == true
        ? snapshot.partnerDisplayName!.trim()
        : snapshot.partnerEmail;
    return StatsViewModel(
      ownerName: displayName,
      isPartnerView: true,
      period: period,
      report: report,
      todaySummary: period == StatsViewMode.today ? report : null,
      weeklySummary: period == StatsViewMode.week ? report : null,
      monthlySummary: period == StatsViewMode.month ? report : null,
      prayerStats: _sectionPayload(report, 'prayer'),
      amalStats: _sectionPayload(report, 'daily_amal'),
      dhikrStats: _sectionPayload(report, 'dhikr'),
      readingStats: _sectionPayload(report, 'reading'),
      chartData: report.days,
      streaks: {'current': report.currentStreak, 'best': report.bestStreak},
      lastUpdatedAt: snapshot.updatedAt,
    );
  }

  final String ownerName;
  final bool isPartnerView;
  final StatsViewMode period;
  final PeriodStatsReport report;
  final PeriodStatsReport? todaySummary;
  final PeriodStatsReport? weeklySummary;
  final PeriodStatsReport? monthlySummary;
  final Map<String, dynamic> prayerStats;
  final Map<String, dynamic> amalStats;
  final Map<String, dynamic> dhikrStats;
  final Map<String, dynamic> readingStats;
  final List<CalendarDaySummary> chartData;
  final Map<String, int> streaks;
  final DateTime? lastUpdatedAt;

  Map<String, dynamic> toSafeSnapshotPayload() {
    return safeStatsSnapshotPayload(period: period, report: report);
  }

  String get publishFingerprint {
    final payload = toSafeSnapshotPayload();

    return Object.hashAll([
      period,
      payload['start_date'],
      payload['end_date'],
      payload['overall_progress'],
      payload['active_days'],
      payload['total_days'],
      payload['completed_count'],
      payload['target_count'],
      payload['partial_count'],
      payload['missed_count'],
      payload['current_streak'],
      payload['best_streak'],
      payload['section_progress'].toString(),
      payload['days'].toString(),
      payload['has_meaningful_stats_data'],
    ]).toString();
  }
}

Map<String, dynamic> safeStatsSnapshotPayload({
  required StatsViewMode period,
  required PeriodStatsReport report,
}) {
  final safeDays = report.days
      .map(_partnerSafeDaySummary)
      .toList(growable: false);

  final analysisDays = _partnerSafeAnalysisDays(report: report, days: safeDays);

  final hasMeaningfulStatsData = analysisDays.any(
    (day) => day.hasAnyRecord || day.hasAnyActivity,
  );

  final overallProgress = hasMeaningfulStatsData
      ? _partnerAverageProgress(analysisDays)
      : 0.0;

  final activeDays = hasMeaningfulStatsData
      ? analysisDays.where((day) => day.hasAnyActivity).length
      : 0;

  final completedCount = hasMeaningfulStatsData
      ? analysisDays.fold<int>(0, (sum, day) => sum + day.completedCount)
      : 0;

  final targetCount = hasMeaningfulStatsData
      ? analysisDays.fold<int>(0, (sum, day) => sum + day.targetCount)
      : 0;

  final partialCount = hasMeaningfulStatsData
      ? analysisDays.fold<int>(0, (sum, day) => sum + day.partialCount)
      : 0;

  final missedCount = hasMeaningfulStatsData
      ? analysisDays.fold<int>(0, (sum, day) => sum + day.missedCount)
      : 0;

  final currentStreak = hasMeaningfulStatsData
      ? _partnerCurrentStreak(analysisDays, report.endDate)
      : 0;

  final bestStreak = hasMeaningfulStatsData
      ? _partnerBestStreak(analysisDays)
      : 0;

  final sectionProgress = hasMeaningfulStatsData
      ? _partnerSafeSectionProgress(analysisDays)
      : const <String, double>{};

  return {
    'schema_version': 1,
    'period': _statsPeriodForMode(period).rpcValue,
    'start_date': partner.formatPartnerSummaryDate(report.startDate),
    'end_date': partner.formatPartnerSummaryDate(report.endDate),
    'overall_progress': overallProgress,
    'progress_percent': (overallProgress * 100).round(),
    'active_days': activeDays,
    'total_days': analysisDays.length,
    'completed_count': completedCount,
    'target_count': targetCount,
    'partial_count': partialCount,
    'missed_count': missedCount,
    'current_streak': currentStreak,
    'best_streak': bestStreak,
    'section_stats': {
      'prayer': _partnerProgressPayload(sectionProgress['prayer'] ?? 0.0),
      'daily_amal': _partnerProgressPayload(
        sectionProgress['daily_amal'] ?? 0.0,
      ),
      'dhikr': _partnerProgressPayload(sectionProgress['dhikr'] ?? 0.0),
      'reading': _partnerProgressPayload(sectionProgress['reading'] ?? 0.0),
      'kaza': _partnerProgressPayload(sectionProgress['kaza'] ?? 0.0),
    },
    'section_progress': sectionProgress,
    'days': [for (final day in safeDays) _safeDayPayload(day)],
    'has_meaningful_stats_data': hasMeaningfulStatsData,
  };
}

CalendarDaySummary _partnerSafeDaySummary(CalendarDaySummary day) {
  final completedCount = day.completedCount - day.reflectionPositiveCount;
  final targetCount = day.targetCount - day.reflectionTotalCount;

  final safeCompletedCount = completedCount < 0 ? 0 : completedCount;
  final safeTargetCount = targetCount < 0 ? 0 : targetCount;

  final calculatedNotMarked =
      safeTargetCount - safeCompletedCount - day.partialCount - day.missedCount;

  final safeNotMarkedCount = calculatedNotMarked < 0 ? 0 : calculatedNotMarked;

  final hasAnyActivity =
      day.prayerCompletedCount > 0 ||
      day.amalCompletedCount > 0 ||
      day.dhikrCompletedTotal > 0 ||
      day.readingCompletedTotal > 0 ||
      day.partialCount > 0 ||
      day.kazaCompletedCount > 0;

  final hasAnyRecord =
      hasAnyActivity || day.prayerMissedCount > 0 || day.missedCount > 0;

  return CalendarDaySummary(
    date: day.date,
    overallProgress: _partnerSafeDayProgress(
      day,
      safeCompletedCount: safeCompletedCount,
      safeTargetCount: safeTargetCount,
    ),
    completedCount: safeCompletedCount,
    targetCount: safeTargetCount,
    partialCount: day.partialCount,
    missedCount: day.missedCount,
    notMarkedCount: safeNotMarkedCount,
    prayerCompletedCount: day.prayerCompletedCount,
    prayerTargetCount: day.prayerTargetCount,
    prayerScore: day.prayerScore,
    amalCompletedCount: day.amalCompletedCount,
    amalTargetCount: day.amalTargetCount,
    dhikrCompletedTotal: day.dhikrCompletedTotal,
    dhikrTargetTotal: day.dhikrTargetTotal,
    dhikrAverageProgress: day.dhikrAverageProgress,
    readingCompletedTotal: day.readingCompletedTotal,
    readingTargetTotal: day.readingTargetTotal,
    readingCompletedPlanCount: day.readingCompletedPlanCount,
    readingTotalPlanCount: day.readingTotalPlanCount,
    readingAverageProgress: day.readingAverageProgress,
    reflectionPositiveCount: 0,
    reflectionTotalCount: 0,
    kazaCompletedCount: day.kazaCompletedCount,
    hasAnyActivity: hasAnyActivity,
    hasAnyRecord: hasAnyRecord,
    hasPrivateReflection: false,
    prayerFardCompletedRakats: day.prayerFardCompletedRakats,
    prayerFardTargetRakats: day.prayerFardTargetRakats,
    prayerSunnahCompletedRakats: day.prayerSunnahCompletedRakats,
    prayerSunnahTargetRakats: day.prayerSunnahTargetRakats,
    prayerJamaatCount: day.prayerJamaatCount,
    prayerAloneCount: day.prayerAloneCount,
    prayerLateKazaCount: day.prayerLateKazaCount,
    prayerMissedCount: day.prayerMissedCount,
    correctionCompletedCount: 0,
    correctionTargetCount: 0,
  );
}

double _partnerSafeDayProgress(
  CalendarDaySummary day, {
  required int safeCompletedCount,
  required int safeTargetCount,
}) {
  final progresses = <double>[];

  if (day.prayerTargetCount > 0) {
    progresses.add(_partnerRatio(day.prayerScore, day.prayerTargetCount));
  }

  if (day.amalTargetCount > 0) {
    progresses.add(_partnerRatio(day.amalCompletedCount, day.amalTargetCount));
  }

  final rawDhikrItemCount =
      safeTargetCount -
      day.prayerTargetCount -
      day.amalTargetCount -
      day.readingTotalPlanCount;

  final dhikrItemCount = rawDhikrItemCount < 0 ? 0 : rawDhikrItemCount;

  final rawDhikrCompletedItemCount =
      safeCompletedCount -
      day.prayerCompletedCount -
      day.amalCompletedCount -
      day.readingCompletedPlanCount;

  final dhikrCompletedItemCount = rawDhikrCompletedItemCount < 0
      ? 0
      : rawDhikrCompletedItemCount;

  if (dhikrItemCount > 0) {
    // Same as the user's own stats: the average of each dhikr's progress
    // (a total ratio let one big target outweigh the others).
    progresses.add(
      day.dhikrTargetTotal > 0
          ? day.dhikrAverageProgress.clamp(0.0, 1.0).toDouble()
          : _partnerRatio(dhikrCompletedItemCount, dhikrItemCount),
    );
  }

  if (day.readingTotalPlanCount > 0) {
    progresses.add(day.readingAverageProgress.clamp(0.0, 1.0).toDouble());
  }

  if (progresses.isEmpty) return 0.0;

  return progresses.reduce((sum, progress) => sum + progress) /
      progresses.length;
}

List<CalendarDaySummary> _partnerSafeAnalysisDays({
  required PeriodStatsReport report,
  required List<CalendarDaySummary> days,
}) {
  final today = AppDateUtils.dateOnly(DateTime.now());
  final normalizedEndDate = AppDateUtils.dateOnly(report.endDate);
  final limitDate = normalizedEndDate.isBefore(today)
      ? normalizedEndDate
      : today;

  final eligibleDays = [...days]
    ..sort((first, second) => first.date.compareTo(second.date));

  final limitedDays = eligibleDays
      .where((day) => !day.date.isAfter(limitDate))
      .toList(growable: false);

  if (limitedDays.isEmpty || report.totalDays <= 0) {
    return const <CalendarDaySummary>[];
  }

  final requestedDayCount = report.totalDays > limitedDays.length
      ? limitedDays.length
      : report.totalDays;

  final localAnalysisDays = limitedDays.sublist(
    limitedDays.length - requestedDayCount,
  );

  final firstSafeTrackedIndex = localAnalysisDays.indexWhere(
    (day) => day.hasAnyRecord || day.hasAnyActivity,
  );

  if (firstSafeTrackedIndex < 0) {
    return const <CalendarDaySummary>[];
  }

  if (requestedDayCount == limitedDays.length) {
    return localAnalysisDays;
  }

  return localAnalysisDays.sublist(firstSafeTrackedIndex);
}

double _partnerAverageProgress(List<CalendarDaySummary> days) {
  if (days.isEmpty) return 0.0;

  final total = days.fold<double>(0.0, (sum, day) => sum + day.overallProgress);

  return total / days.length;
}

int _partnerCurrentStreak(List<CalendarDaySummary> days, DateTime endDate) {
  if (days.isEmpty) return 0;

  final today = AppDateUtils.dateOnly(DateTime.now());
  final normalizedEndDate = AppDateUtils.dateOnly(endDate);
  final limitDate = normalizedEndDate.isBefore(today)
      ? normalizedEndDate
      : today;

  final sortedDays = [...days]
    ..sort((first, second) => first.date.compareTo(second.date));

  var index = sortedDays.lastIndexWhere((day) => !day.date.isAfter(limitDate));

  if (index < 0) return 0;

  if (sortedDays[index].date == today &&
      sortedDays[index].overallProgress < 0.85) {
    index--;
  }

  var streak = 0;

  for (; index >= 0; index--) {
    if (sortedDays[index].overallProgress >= 0.85) {
      streak++;
    } else {
      break;
    }
  }

  return streak;
}

int _partnerBestStreak(List<CalendarDaySummary> days) {
  var current = 0;
  var best = 0;

  for (final day in days) {
    if (day.overallProgress >= 0.85) {
      current++;
      if (current > best) best = current;
    } else {
      current = 0;
    }
  }

  return best;
}

Map<String, double> _partnerSafeSectionProgress(List<CalendarDaySummary> days) {
  final prayerScoreTotal = days.fold<double>(
    0.0,
    (sum, day) => sum + day.prayerScore,
  );

  final prayerTargetTotal = days.fold<int>(
    0,
    (sum, day) => sum + day.prayerTargetCount,
  );

  final amalCompletedTotal = days.fold<int>(
    0,
    (sum, day) => sum + day.amalCompletedCount,
  );

  final amalTargetTotal = days.fold<int>(
    0,
    (sum, day) => sum + day.amalTargetCount,
  );

  final dhikrDays = days
      .where((day) => day.dhikrCompletedTotal > 0 || day.dhikrTargetTotal > 0)
      .toList(growable: false);

  final readingDays = days
      .where((day) => day.readingTotalPlanCount > 0)
      .toList(growable: false);

  final readingProgress = readingDays.isEmpty
      ? 0.0
      : readingDays.fold<double>(
              0.0,
              (sum, day) => sum + day.readingAverageProgress,
            ) /
            readingDays.length;

  final kazaCompletedCount = days.fold<int>(
    0,
    (sum, day) => sum + day.kazaCompletedCount,
  );

  return {
    'prayer': _partnerRatio(prayerScoreTotal, prayerTargetTotal),
    'daily_amal': _partnerRatio(amalCompletedTotal, amalTargetTotal),
    'dhikr': dhikrDays.isEmpty
        ? 0.0
        : (dhikrDays.fold<double>(
                    0.0,
                    (sum, day) => sum + day.dhikrAverageProgress,
                  ) /
                  dhikrDays.length)
              .clamp(0.0, 1.0)
              .toDouble(),
    'reading': readingProgress.clamp(0.0, 1.0).toDouble(),
    'kaza': kazaCompletedCount > 0 ? 1.0 : 0.0,
  };
}

Map<String, dynamic> _partnerProgressPayload(double progress) {
  final normalizedProgress = progress.clamp(0.0, 1.0).toDouble();

  return {
    'progress': normalizedProgress,
    'progress_percent': (normalizedProgress * 100).round(),
  };
}

double _partnerRatio(num completed, num target) {
  if (target <= 0) return 0.0;

  return (completed / target).clamp(0.0, 1.0).toDouble();
}

DateTime normalizedPartnerStatsSummaryDate({
  required StatsViewMode mode,
  required DateTime anchor,
  DateTime? reportStartDate,
}) {
  final normalizedAnchor = AppDateUtils.dateOnly(anchor);

  return switch (mode) {
    StatsViewMode.today => AppDateUtils.dateOnly(
      reportStartDate ?? normalizedAnchor,
    ),
    StatsViewMode.week =>
      reportStartDate != null
          ? AppDateUtils.dateOnly(reportStartDate)
          : normalizedAnchor.subtract(const Duration(days: 6)),
    StatsViewMode.month => DateTime(
      normalizedAnchor.year,
      normalizedAnchor.month,
    ),
  };
}

PeriodStatsReport _reportFromPartnerPayload(
  Map<String, dynamic> payload,
  StatsViewMode mode,
  DateTime fallbackSummaryDate,
) {
  final startDate = _readDate(
    payload['start_date'],
    fallback: fallbackSummaryDate,
  );
  final endDate = _readDate(payload['end_date'], fallback: startDate);
  final rawDays = payload['days'];
  final days = rawDays is List
      ? rawDays
            .map(_nullableMap)
            .whereType<Map<String, dynamic>>()
            .map(_dayFromPartnerPayload)
            .toList(growable: false)
      : <CalendarDaySummary>[];
  final chartDays = days.isEmpty
      ? [_syntheticDayFromPayload(payload, fallbackSummaryDate)]
      : days;

  return PeriodStatsReport(
    startDate: startDate,
    endDate: endDate,
    days: chartDays,
    overallProgress: _readDouble(payload['overall_progress']),
    activeDays: _readInt(payload['active_days']),
    totalDays: _readInt(payload['total_days'], fallback: chartDays.length),
    completedCount: _readInt(payload['completed_count']),
    targetCount: _readInt(payload['target_count']),
    partialCount: _readInt(payload['partial_count']),
    missedCount: _readInt(payload['missed_count']),
    currentStreak: _readInt(payload['current_streak']),
    bestStreak: _readInt(payload['best_streak']),
    sectionProgress: _readProgressMap(payload['section_progress']),
    hasMeaningfulStatsData: _readBool(
      payload['has_meaningful_stats_data'],
      fallback: chartDays.any((day) => day.hasAnyRecord || day.hasAnyActivity),
    ),
  );
}

Map<String, dynamic> _sectionPayload(PeriodStatsReport report, String key) {
  final progress = report.sectionProgress[key] ?? 0.0;
  return {'progress': progress, 'progress_percent': (progress * 100).round()};
}

Map<String, dynamic> _safeDayPayload(CalendarDaySummary day) {
  return {
    'date': partner.formatPartnerSummaryDate(day.date),
    'overall_progress': day.overallProgress,
    'completed_count': day.completedCount,
    'target_count': day.targetCount,
    'partial_count': day.partialCount,
    'missed_count': day.missedCount,
    'not_marked_count': day.notMarkedCount,
    'prayer_completed_count': day.prayerCompletedCount,
    'prayer_target_count': day.prayerTargetCount,
    'prayer_score': day.prayerScore,
    'prayer_fard_completed_rakats': day.prayerFardCompletedRakats,
    'prayer_fard_target_rakats': day.prayerFardTargetRakats,
    'prayer_sunnah_completed_rakats': day.prayerSunnahCompletedRakats,
    'prayer_sunnah_target_rakats': day.prayerSunnahTargetRakats,
    'prayer_jamaat_count': day.prayerJamaatCount,
    'prayer_alone_count': day.prayerAloneCount,
    'prayer_late_kaza_count': day.prayerLateKazaCount,
    'prayer_missed_count': day.prayerMissedCount,
    'amal_completed_count': day.amalCompletedCount,
    'amal_target_count': day.amalTargetCount,
    'dhikr_completed_total': day.dhikrCompletedTotal,
    'dhikr_target_total': day.dhikrTargetTotal,
    'dhikr_average_progress': day.dhikrAverageProgress,
    'reading_completed_total': day.readingCompletedTotal,
    'reading_target_total': day.readingTargetTotal,
    'reading_completed_plan_count': day.readingCompletedPlanCount,
    'reading_total_plan_count': day.readingTotalPlanCount,
    'reading_average_progress': day.readingAverageProgress,
    'kaza_completed_count': day.kazaCompletedCount,
    'has_any_activity': day.hasAnyActivity,
    'has_any_record': day.hasAnyRecord,
  };
}

CalendarDaySummary _dayFromPartnerPayload(Map<String, dynamic> payload) {
  final date = _readDate(payload['date'], fallback: DateTime.now());
  return CalendarDaySummary(
    date: date,
    overallProgress: _readDouble(payload['overall_progress']),
    completedCount: _readInt(payload['completed_count']),
    targetCount: _readInt(payload['target_count']),
    partialCount: _readInt(payload['partial_count']),
    missedCount: _readInt(payload['missed_count']),
    notMarkedCount: _readInt(payload['not_marked_count']),
    prayerCompletedCount: _readInt(payload['prayer_completed_count']),
    prayerTargetCount: _readInt(payload['prayer_target_count']),
    prayerScore: _readDouble(payload['prayer_score']),
    prayerFardCompletedRakats: _readInt(
      payload['prayer_fard_completed_rakats'],
    ),
    prayerFardTargetRakats: _readInt(payload['prayer_fard_target_rakats']),
    prayerSunnahCompletedRakats: _readInt(
      payload['prayer_sunnah_completed_rakats'],
    ),
    prayerSunnahTargetRakats: _readInt(payload['prayer_sunnah_target_rakats']),
    prayerJamaatCount: _readInt(payload['prayer_jamaat_count']),
    prayerAloneCount: _readInt(payload['prayer_alone_count']),
    prayerLateKazaCount: _readInt(payload['prayer_late_kaza_count']),
    prayerMissedCount: _readInt(payload['prayer_missed_count']),
    amalCompletedCount: _readInt(payload['amal_completed_count']),
    amalTargetCount: _readInt(payload['amal_target_count']),
    dhikrCompletedTotal: _readInt(payload['dhikr_completed_total']),
    dhikrTargetTotal: _readInt(payload['dhikr_target_total']),
    dhikrAverageProgress: _readDouble(payload['dhikr_average_progress']),
    readingCompletedTotal: _readDouble(payload['reading_completed_total']),
    readingTargetTotal: _readDouble(payload['reading_target_total']),
    readingCompletedPlanCount: _readInt(
      payload['reading_completed_plan_count'],
    ),
    readingTotalPlanCount: _readInt(payload['reading_total_plan_count']),
    readingAverageProgress: _readDouble(payload['reading_average_progress']),
    reflectionPositiveCount: 0,
    reflectionTotalCount: 0,
    kazaCompletedCount: _readInt(payload['kaza_completed_count']),
    hasAnyActivity: _readBool(payload['has_any_activity']),
    hasAnyRecord: _readBool(payload['has_any_record']),
    hasPrivateReflection: false,
  );
}

CalendarDaySummary _syntheticDayFromPayload(
  Map<String, dynamic> payload,
  DateTime fallbackDate,
) {
  return CalendarDaySummary(
    date: _readDate(payload['start_date'], fallback: fallbackDate),
    overallProgress: _readDouble(payload['overall_progress']),
    completedCount: _readInt(payload['completed_count']),
    targetCount: _readInt(payload['target_count']),
    partialCount: _readInt(payload['partial_count']),
    missedCount: _readInt(payload['missed_count']),
    notMarkedCount: 0,
    prayerCompletedCount: 0,
    prayerTargetCount: 0,
    prayerScore: 0.0,
    amalCompletedCount: 0,
    amalTargetCount: 0,
    dhikrCompletedTotal: 0,
    dhikrTargetTotal: 0,
    dhikrAverageProgress: 0,
    readingCompletedTotal: 0,
    readingTargetTotal: 0,
    readingCompletedPlanCount: 0,
    readingTotalPlanCount: 0,
    readingAverageProgress: 0,
    reflectionPositiveCount: 0,
    reflectionTotalCount: 0,
    kazaCompletedCount: 0,
    hasAnyActivity: _readInt(payload['active_days']) > 0,
    hasAnyRecord: _readBool(payload['has_meaningful_stats_data']),
    hasPrivateReflection: false,
  );
}

Map<String, double> _readProgressMap(Object? value) {
  final map = _nullableMap(value);
  if (map == null) return const {};
  final result = <String, double>{};
  for (final entry in map.entries) {
    if (entry.key == 'reflection') continue;
    result[entry.key] = _readDouble(entry.value);
  }
  return result;
}

Map<String, dynamic>? _nullableMap(Object? value) {
  if (value == null) return null;
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return null;
}

DateTime _readDate(Object? value, {required DateTime fallback}) {
  if (value is String && value.isNotEmpty) {
    return AppDateUtils.dateOnly(DateTime.parse(value));
  }
  return AppDateUtils.dateOnly(fallback);
}

int _readInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _readDouble(Object? value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

bool _readBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

partner.StatsPeriod _statsPeriodForMode(StatsViewMode mode) {
  return switch (mode) {
    StatsViewMode.today => partner.StatsPeriod.today,
    StatsViewMode.week => partner.StatsPeriod.week,
    StatsViewMode.month => partner.StatsPeriod.month,
  };
}
