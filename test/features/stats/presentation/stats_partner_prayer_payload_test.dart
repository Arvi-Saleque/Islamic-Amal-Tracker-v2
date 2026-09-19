import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_models.dart'
    as partner;
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/stats_screen.dart';

void main() {
  group('partner weekly prayer snapshot', () {
    test(
      'preserves the complete prayer breakdown through payload round trip',
      () {
        final date = DateTime(2026, 6, 30);

        final day = CalendarDaySummary(
          date: date,
          overallProgress: 0.75,
          completedCount: 8,
          targetCount: 10,
          partialCount: 1,
          missedCount: 1,
          notMarkedCount: 0,
          prayerCompletedCount: 4,
          prayerTargetCount: 5,
          prayerScore: 0.8,
          prayerFardCompletedRakats: 13,
          prayerFardTargetRakats: 17,
          prayerSunnahCompletedRakats: 8,
          prayerSunnahTargetRakats: 12,
          prayerJamaatCount: 2,
          prayerAloneCount: 1,
          prayerLateKazaCount: 1,
          prayerMissedCount: 1,
          amalCompletedCount: 2,
          amalTargetCount: 3,
          dhikrCompletedTotal: 80,
          dhikrTargetTotal: 100,
          dhikrAverageProgress: 0,
          readingCompletedTotal: 8,
          readingTargetTotal: 10,
          readingCompletedPlanCount: 1,
          readingTotalPlanCount: 1,
          readingAverageProgress: 0.8,
          reflectionPositiveCount: 0,
          reflectionTotalCount: 0,
          kazaCompletedCount: 0,
          hasAnyActivity: true,
          hasAnyRecord: true,
          hasPrivateReflection: false,
        );

        final report = PeriodStatsReport(
          startDate: date,
          endDate: date,
          days: [day],
          overallProgress: 0.75,
          activeDays: 1,
          totalDays: 1,
          completedCount: 8,
          targetCount: 10,
          partialCount: 1,
          missedCount: 1,
          currentStreak: 1,
          bestStreak: 1,
          sectionProgress: const {
            'prayer': 0.8,
            'daily_amal': 0.67,
            'dhikr': 0.8,
            'reading': 0.8,
          },
          hasMeaningfulStatsData: true,
          prayerFardCompletedRakats: 13,
          prayerFardTargetRakats: 17,
          prayerSunnahCompletedRakats: 8,
          prayerSunnahTargetRakats: 12,
          prayerJamaatCount: 2,
          prayerAloneCount: 1,
          prayerLateKazaCount: 1,
          prayerMissedCount: 1,
        );

        final payload = safeStatsSnapshotPayload(
          period: StatsViewMode.week,
          report: report,
        );

        final rawDays = payload['days'] as List<dynamic>;
        final rawDay = Map<String, dynamic>.from(rawDays.single as Map);

        expect(rawDay['prayer_fard_completed_rakats'], 13);
        expect(rawDay['prayer_fard_target_rakats'], 17);
        expect(rawDay['prayer_sunnah_completed_rakats'], 8);
        expect(rawDay['prayer_sunnah_target_rakats'], 12);
        expect(rawDay['prayer_jamaat_count'], 2);
        expect(rawDay['prayer_alone_count'], 1);
        expect(rawDay['prayer_late_kaza_count'], 1);
        expect(rawDay['prayer_missed_count'], 1);

        final snapshot = partner.PartnerStatsSnapshot(
          partnerUserId: 'friend-user-id',
          partnerDisplayName: 'Friend',
          partnerEmail: 'friend@example.com',
          period: partner.StatsPeriod.week,
          summaryDate: date,
          payloadJson: payload,
          updatedAt: DateTime(2026, 6, 30, 18),
        );

        final viewModel = StatsViewModel.partner(
          snapshot: snapshot,
          period: StatsViewMode.week,
        );

        final restoredDay = viewModel.report.days.single;

        expect(restoredDay.prayerFardCompletedRakats, 13);
        expect(restoredDay.prayerFardTargetRakats, 17);
        expect(restoredDay.prayerSunnahCompletedRakats, 8);
        expect(restoredDay.prayerSunnahTargetRakats, 12);
        expect(restoredDay.prayerJamaatCount, 2);
        expect(restoredDay.prayerAloneCount, 1);
        expect(restoredDay.prayerLateKazaCount, 1);
        expect(restoredDay.prayerMissedCount, 1);
      },
    );

    test('older snapshots without prayer breakdown remain readable', () {
      final date = DateTime(2026, 6, 30);

      final snapshot = partner.PartnerStatsSnapshot(
        partnerUserId: 'friend-user-id',
        partnerEmail: 'friend@example.com',
        period: partner.StatsPeriod.week,
        summaryDate: date,
        updatedAt: DateTime(2026, 6, 30, 18),
        payloadJson: {
          'schema_version': 1,
          'period': 'week',
          'start_date': '2026-06-30',
          'end_date': '2026-06-30',
          'overall_progress': 0.5,
          'active_days': 1,
          'total_days': 1,
          'completed_count': 1,
          'target_count': 2,
          'partial_count': 0,
          'missed_count': 1,
          'current_streak': 0,
          'best_streak': 0,
          'section_progress': <String, double>{},
          'has_meaningful_stats_data': true,
          'days': [
            {
              'date': '2026-06-30',
              'overall_progress': 0.5,
              'completed_count': 1,
              'target_count': 2,
              'partial_count': 0,
              'missed_count': 1,
              'not_marked_count': 0,
              'prayer_completed_count': 1,
              'prayer_target_count': 2,
              'prayer_score': 0.5,
              'has_any_activity': true,
              'has_any_record': true,
            },
          ],
        },
      );

      final viewModel = StatsViewModel.partner(
        snapshot: snapshot,
        period: StatsViewMode.week,
      );

      final restoredDay = viewModel.report.days.single;

      expect(restoredDay.prayerFardCompletedRakats, 0);
      expect(restoredDay.prayerFardTargetRakats, 0);
      expect(restoredDay.prayerSunnahCompletedRakats, 0);
      expect(restoredDay.prayerSunnahTargetRakats, 0);
      expect(restoredDay.prayerJamaatCount, 0);
      expect(restoredDay.prayerAloneCount, 0);
      expect(restoredDay.prayerLateKazaCount, 0);
      expect(restoredDay.prayerMissedCount, 0);
    });
  });
}
