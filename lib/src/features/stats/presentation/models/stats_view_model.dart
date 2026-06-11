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
      monthlySummary:
          period == StatsViewMode.month || period == StatsViewMode.calendar
          ? report
          : null,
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
      monthlySummary:
          period == StatsViewMode.month || period == StatsViewMode.calendar
          ? report
          : null,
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
    return Object.hash(
      period,
      report.startDate,
      report.endDate,
      report.progressPercent,
      report.completedCount,
      report.targetCount,
      report.activeDays,
      report.currentStreak,
      report.bestStreak,
      report.days.length,
    ).toString();
  }
}

Map<String, dynamic> safeStatsSnapshotPayload({
  required StatsViewMode period,
  required PeriodStatsReport report,
}) {
  return {
    'schema_version': 1,
    'period': _statsPeriodForMode(period).rpcValue,
    'start_date': partner.formatPartnerSummaryDate(report.startDate),
    'end_date': partner.formatPartnerSummaryDate(report.endDate),
    'overall_progress': report.overallProgress,
    'progress_percent': report.progressPercent,
    'active_days': report.activeDays,
    'total_days': report.totalDays,
    'completed_count': report.completedCount,
    'target_count': report.targetCount,
    'partial_count': report.partialCount,
    'missed_count': report.missedCount,
    'current_streak': report.currentStreak,
    'best_streak': report.bestStreak,
    'section_stats': {
      'prayer': _sectionPayload(report, 'prayer'),
      'daily_amal': _sectionPayload(report, 'daily_amal'),
      'dhikr': _sectionPayload(report, 'dhikr'),
      'reading': _sectionPayload(report, 'reading'),
      'kaza': _sectionPayload(report, 'kaza'),
    },
    'section_progress': Map<String, double>.from(report.sectionProgress)
      ..remove('reflection'),
    'days': [for (final day in report.days) _safeDayPayload(day)],
    'has_meaningful_stats_data': report.hasMeaningfulStatsData,
  };
}

DateTime normalizedPartnerStatsSummaryDate({
  required StatsViewMode mode,
  required DateTime anchor,
  DateTime? reportStartDate,
}) {
  final normalized = AppDateUtils.dateOnly(reportStartDate ?? anchor);
  return switch (mode) {
    StatsViewMode.today => normalized,
    StatsViewMode.week => normalized.subtract(
      Duration(days: normalized.weekday - DateTime.monday),
    ),
    StatsViewMode.month ||
    StatsViewMode.calendar => DateTime(normalized.year, normalized.month),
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
    'amal_completed_count': day.amalCompletedCount,
    'amal_target_count': day.amalTargetCount,
    'dhikr_completed_total': day.dhikrCompletedTotal,
    'dhikr_target_total': day.dhikrTargetTotal,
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
    amalCompletedCount: _readInt(payload['amal_completed_count']),
    amalTargetCount: _readInt(payload['amal_target_count']),
    dhikrCompletedTotal: _readInt(payload['dhikr_completed_total']),
    dhikrTargetTotal: _readInt(payload['dhikr_target_total']),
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
    StatsViewMode.month || StatsViewMode.calendar => partner.StatsPeriod.month,
  };
}
