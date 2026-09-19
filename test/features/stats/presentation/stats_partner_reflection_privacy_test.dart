import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/stats_screen.dart';

void main() {
  group('partner reflection privacy', () {
    test(
      'reflection changes do not alter a public activity snapshot or fingerprint',
      () {
        final date = DateTime(2025, 6, 30);

        final withoutReflection = _report(
          day: _publicPrayerDay(
            date: date,
            reflectionPositiveCount: 0,
            reflectionTotalCount: 0,
            hasPrivateReflection: false,
            completedCount: 1,
            targetCount: 1,
            notMarkedCount: 0,
            overallProgress: 1,
            correctionCompletedCount: 0,
            correctionTargetCount: 0,
          ),
          completedCount: 1,
          targetCount: 1,
          overallProgress: 1,
          reflectionProgress: 0,
          correctionCompletedCount: 0,
          correctionTargetCount: 0,
        );

        final withPrivatePositiveReflection = _report(
          day: _publicPrayerDay(
            date: date,
            reflectionPositiveCount: 1,
            reflectionTotalCount: 1,
            hasPrivateReflection: true,
            completedCount: 2,
            targetCount: 2,
            notMarkedCount: 0,
            overallProgress: 1,
            correctionCompletedCount: 1,
            correctionTargetCount: 1,
          ),
          completedCount: 2,
          targetCount: 2,
          overallProgress: 1,
          reflectionProgress: 1,
          correctionCompletedCount: 1,
          correctionTargetCount: 1,
        );

        final withPrivateNotMarkedReflection = _report(
          day: _publicPrayerDay(
            date: date,
            reflectionPositiveCount: 0,
            reflectionTotalCount: 1,
            hasPrivateReflection: true,
            completedCount: 1,
            targetCount: 2,
            notMarkedCount: 1,
            overallProgress: 0.5,
            correctionCompletedCount: 0,
            correctionTargetCount: 1,
          ),
          completedCount: 1,
          targetCount: 2,
          overallProgress: 0.5,
          reflectionProgress: 0,
          correctionCompletedCount: 0,
          correctionTargetCount: 1,
        );

        final baselinePayload = safeStatsSnapshotPayload(
          period: StatsViewMode.week,
          report: withoutReflection,
        );

        final positivePayload = safeStatsSnapshotPayload(
          period: StatsViewMode.week,
          report: withPrivatePositiveReflection,
        );

        final notMarkedPayload = safeStatsSnapshotPayload(
          period: StatsViewMode.week,
          report: withPrivateNotMarkedReflection,
        );

        expect(positivePayload, equals(baselinePayload));
        expect(notMarkedPayload, equals(baselinePayload));

        final baselineFingerprint = StatsViewModel.local(
          period: StatsViewMode.week,
          report: withoutReflection,
        ).publishFingerprint;

        final positiveFingerprint = StatsViewModel.local(
          period: StatsViewMode.week,
          report: withPrivatePositiveReflection,
        ).publishFingerprint;

        final notMarkedFingerprint = StatsViewModel.local(
          period: StatsViewMode.week,
          report: withPrivateNotMarkedReflection,
        ).publishFingerprint;

        expect(positiveFingerprint, baselineFingerprint);
        expect(notMarkedFingerprint, baselineFingerprint);

        final encodedPayload = jsonEncode(positivePayload);

        expect(encodedPayload, isNot(contains('reflection')));
        expect(encodedPayload, isNot(contains('correction')));
        expect(positivePayload['completed_count'], 1);
        expect(positivePayload['target_count'], 1);
        expect(positivePayload['overall_progress'], 1);
      },
    );

    test(
      'reflection-only activity produces the same partner snapshot as no public data',
      () {
        final date = DateTime(2025, 6, 30);

        final noPublicData = _report(
          day: _reflectionOnlyDay(
            date: date,
            reflectionPositiveCount: 0,
            reflectionTotalCount: 0,
            completedCount: 0,
            targetCount: 0,
            notMarkedCount: 0,
            overallProgress: 0,
            hasAnyActivity: false,
            hasAnyRecord: false,
            hasPrivateReflection: false,
            correctionCompletedCount: 0,
            correctionTargetCount: 0,
          ),
          completedCount: 0,
          targetCount: 0,
          overallProgress: 0,
          reflectionProgress: 0,
          activeDays: 0,
          totalDays: 0,
          hasMeaningfulStatsData: false,
          correctionCompletedCount: 0,
          correctionTargetCount: 0,
        );

        final privatePositiveReflectionOnly = _report(
          day: _reflectionOnlyDay(
            date: date,
            reflectionPositiveCount: 1,
            reflectionTotalCount: 1,
            completedCount: 1,
            targetCount: 1,
            notMarkedCount: 0,
            overallProgress: 1,
            hasAnyActivity: true,
            hasAnyRecord: true,
            hasPrivateReflection: true,
            correctionCompletedCount: 1,
            correctionTargetCount: 1,
          ),
          completedCount: 1,
          targetCount: 1,
          overallProgress: 1,
          reflectionProgress: 1,
          activeDays: 1,
          totalDays: 1,
          hasMeaningfulStatsData: true,
          correctionCompletedCount: 1,
          correctionTargetCount: 1,
        );

        final privateNotMarkedReflectionOnly = _report(
          day: _reflectionOnlyDay(
            date: date,
            reflectionPositiveCount: 0,
            reflectionTotalCount: 1,
            completedCount: 0,
            targetCount: 1,
            notMarkedCount: 1,
            overallProgress: 0,
            hasAnyActivity: false,
            hasAnyRecord: true,
            hasPrivateReflection: true,
            correctionCompletedCount: 0,
            correctionTargetCount: 1,
          ),
          completedCount: 0,
          targetCount: 1,
          overallProgress: 0,
          reflectionProgress: 0,
          activeDays: 0,
          totalDays: 1,
          hasMeaningfulStatsData: true,
          correctionCompletedCount: 0,
          correctionTargetCount: 1,
        );

        final emptyPayload = safeStatsSnapshotPayload(
          period: StatsViewMode.today,
          report: noPublicData,
        );

        final positivePayload = safeStatsSnapshotPayload(
          period: StatsViewMode.today,
          report: privatePositiveReflectionOnly,
        );

        final notMarkedPayload = safeStatsSnapshotPayload(
          period: StatsViewMode.today,
          report: privateNotMarkedReflectionOnly,
        );

        expect(positivePayload, equals(emptyPayload));
        expect(notMarkedPayload, equals(emptyPayload));

        expect(positivePayload['has_meaningful_stats_data'], isFalse);
        expect(positivePayload['active_days'], 0);
        expect(positivePayload['total_days'], 0);
        expect(positivePayload['completed_count'], 0);
        expect(positivePayload['target_count'], 0);
        expect(positivePayload['overall_progress'], 0);

        final emptyFingerprint = StatsViewModel.local(
          period: StatsViewMode.today,
          report: noPublicData,
        ).publishFingerprint;

        final positiveFingerprint = StatsViewModel.local(
          period: StatsViewMode.today,
          report: privatePositiveReflectionOnly,
        ).publishFingerprint;

        final notMarkedFingerprint = StatsViewModel.local(
          period: StatsViewMode.today,
          report: privateNotMarkedReflectionOnly,
        ).publishFingerprint;

        expect(positiveFingerprint, emptyFingerprint);
        expect(notMarkedFingerprint, emptyFingerprint);
      },
    );
  });
}

CalendarDaySummary _publicPrayerDay({
  required DateTime date,
  required int reflectionPositiveCount,
  required int reflectionTotalCount,
  required bool hasPrivateReflection,
  required int completedCount,
  required int targetCount,
  required int notMarkedCount,
  required double overallProgress,
  required int correctionCompletedCount,
  required int correctionTargetCount,
}) {
  return CalendarDaySummary(
    date: date,
    overallProgress: overallProgress,
    completedCount: completedCount,
    targetCount: targetCount,
    partialCount: 0,
    missedCount: 0,
    notMarkedCount: notMarkedCount,
    prayerCompletedCount: 1,
    prayerTargetCount: 1,
    prayerScore: 1,
    prayerFardCompletedRakats: 2,
    prayerFardTargetRakats: 2,
    prayerSunnahCompletedRakats: 2,
    prayerSunnahTargetRakats: 2,
    prayerJamaatCount: 1,
    prayerAloneCount: 0,
    prayerLateKazaCount: 0,
    prayerMissedCount: 0,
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
    reflectionPositiveCount: reflectionPositiveCount,
    reflectionTotalCount: reflectionTotalCount,
    kazaCompletedCount: 0,
    hasAnyActivity: true,
    hasAnyRecord: true,
    hasPrivateReflection: hasPrivateReflection,
    correctionCompletedCount: correctionCompletedCount,
    correctionTargetCount: correctionTargetCount,
  );
}

CalendarDaySummary _reflectionOnlyDay({
  required DateTime date,
  required int reflectionPositiveCount,
  required int reflectionTotalCount,
  required int completedCount,
  required int targetCount,
  required int notMarkedCount,
  required double overallProgress,
  required bool hasAnyActivity,
  required bool hasAnyRecord,
  required bool hasPrivateReflection,
  required int correctionCompletedCount,
  required int correctionTargetCount,
}) {
  return CalendarDaySummary(
    date: date,
    overallProgress: overallProgress,
    completedCount: completedCount,
    targetCount: targetCount,
    partialCount: 0,
    missedCount: 0,
    notMarkedCount: notMarkedCount,
    prayerCompletedCount: 0,
    prayerTargetCount: 0,
    prayerScore: 0,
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
    reflectionPositiveCount: reflectionPositiveCount,
    reflectionTotalCount: reflectionTotalCount,
    kazaCompletedCount: 0,
    hasAnyActivity: hasAnyActivity,
    hasAnyRecord: hasAnyRecord,
    hasPrivateReflection: hasPrivateReflection,
    correctionCompletedCount: correctionCompletedCount,
    correctionTargetCount: correctionTargetCount,
  );
}

PeriodStatsReport _report({
  required CalendarDaySummary day,
  required int completedCount,
  required int targetCount,
  required double overallProgress,
  required double reflectionProgress,
  required int correctionCompletedCount,
  required int correctionTargetCount,
  int activeDays = 1,
  int totalDays = 1,
  bool hasMeaningfulStatsData = true,
}) {
  return PeriodStatsReport(
    startDate: day.date,
    endDate: day.date,
    days: [day],
    overallProgress: overallProgress,
    activeDays: activeDays,
    totalDays: totalDays,
    completedCount: completedCount,
    targetCount: targetCount,
    partialCount: 0,
    missedCount: 0,
    currentStreak: overallProgress >= 0.85 ? 1 : 0,
    bestStreak: overallProgress >= 0.85 ? 1 : 0,
    sectionProgress: {
      'prayer': day.prayerTargetCount > 0 ? 1 : 0,
      'reflection': reflectionProgress,
    },
    hasMeaningfulStatsData: hasMeaningfulStatsData,
    prayerFardCompletedRakats: day.prayerFardCompletedRakats,
    prayerFardTargetRakats: day.prayerFardTargetRakats,
    prayerSunnahCompletedRakats: day.prayerSunnahCompletedRakats,
    prayerSunnahTargetRakats: day.prayerSunnahTargetRakats,
    prayerJamaatCount: day.prayerJamaatCount,
    prayerAloneCount: day.prayerAloneCount,
    prayerLateKazaCount: day.prayerLateKazaCount,
    prayerMissedCount: day.prayerMissedCount,
    correctionCompletedCount: correctionCompletedCount,
    correctionTargetCount: correctionTargetCount,
  );
}
