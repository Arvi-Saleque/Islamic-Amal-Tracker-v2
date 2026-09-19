import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/application/partner_stats_snapshot_sync_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';

void main() {
  group('PartnerStatsSnapshotSyncService', () {
    test(
      'publishes seven daily snapshots, current week, and every touched month',
      () async {
        final published = <_PublishedSnapshot>[];
        final service = PartnerStatsSnapshotSyncService(
          now: () => DateTime(2026, 7, 2, 14),
          loadPartnerStatus: () async => _statusWithAcceptedFriend(),
          loadReport: _loadReport,
          publishSnapshot:
              ({
                required period,
                required summaryDate,
                required payload,
              }) async {
                published.add(
                  _PublishedSnapshot(
                    period: period,
                    summaryDate: summaryDate,
                    payload: payload,
                  ),
                );
              },
        );

        await service.publishRecentSnapshots();

        expect(published, hasLength(10));
        expect(
          published
              .where((snapshot) => snapshot.period == StatsPeriod.today)
              .map((snapshot) => snapshot.summaryDate),
          [
            DateTime(2026, 6, 26),
            DateTime(2026, 6, 27),
            DateTime(2026, 6, 28),
            DateTime(2026, 6, 29),
            DateTime(2026, 6, 30),
            DateTime(2026, 7, 1),
            DateTime(2026, 7, 2),
          ],
        );
        expect(
          published
              .singleWhere((snapshot) => snapshot.period == StatsPeriod.week)
              .summaryDate,
          DateTime(2026, 6, 26),
        );
        expect(
          published
              .where((snapshot) => snapshot.period == StatsPeriod.month)
              .map((snapshot) => snapshot.summaryDate),
          [DateTime(2026, 6), DateTime(2026, 7)],
        );
      },
    );

    test(
      'does nothing when sharing has no accepted or pending connection',
      () async {
        var reportLoadCount = 0;
        var publishCount = 0;
        final service = PartnerStatsSnapshotSyncService(
          now: () => DateTime(2026, 6, 30),
          loadPartnerStatus: () async => PartnerConnectionStatus.empty(),
          loadReport: (period, anchor) async {
            reportLoadCount++;
            return _loadReport(period, anchor);
          },
          publishSnapshot:
              ({
                required period,
                required summaryDate,
                required payload,
              }) async {
                publishCount++;
              },
        );

        await service.publishRecentSnapshots();

        expect(reportLoadCount, 0);
        expect(publishCount, 0);
      },
    );

    test(
      'does not republish unchanged snapshots in the same app session',
      () async {
        var publishCount = 0;
        final service = PartnerStatsSnapshotSyncService(
          now: () => DateTime(2026, 6, 30),
          loadPartnerStatus: () async => _statusWithAcceptedFriend(),
          loadReport: _loadReport,
          publishSnapshot:
              ({
                required period,
                required summaryDate,
                required payload,
              }) async {
                publishCount++;
              },
        );

        await service.publishRecentSnapshots();
        expect(publishCount, 9);

        await service.publishRecentSnapshots();
        expect(publishCount, 9);
      },
    );

    test('republishes only snapshots whose safe payload changed', () async {
      var todayCompleted = 1;
      final published = <_PublishedSnapshot>[];
      final fixedToday = DateTime(2026, 6, 30);
      final service = PartnerStatsSnapshotSyncService(
        now: () => fixedToday,
        loadPartnerStatus: () async => _statusWithAcceptedFriend(),
        loadReport: (period, anchor) {
          final includesToday = switch (period) {
            StatsPeriod.today => anchor == fixedToday,
            StatsPeriod.week => true,
            StatsPeriod.month => true,
          };
          return _loadReport(
            period,
            anchor,
            completedCount: includesToday ? todayCompleted : 1,
          );
        },
        publishSnapshot:
            ({required period, required summaryDate, required payload}) async {
              published.add(
                _PublishedSnapshot(
                  period: period,
                  summaryDate: summaryDate,
                  payload: payload,
                ),
              );
            },
      );

      await service.publishRecentSnapshots();
      expect(published, hasLength(9));

      todayCompleted = 2;
      await service.publishRecentSnapshots();

      expect(published, hasLength(12));
      expect(published.skip(9).map((snapshot) => snapshot.period), [
        StatsPeriod.today,
        StatsPeriod.week,
        StatsPeriod.month,
      ]);
    });
  });
}

Future<PeriodStatsReport> _loadReport(
  StatsPeriod period,
  DateTime rawAnchor, {
  int completedCount = 1,
}) async {
  final anchor = DateTime(rawAnchor.year, rawAnchor.month, rawAnchor.day);
  final startDate = switch (period) {
    StatsPeriod.today => anchor,
    StatsPeriod.week => anchor.subtract(const Duration(days: 6)),
    StatsPeriod.month => DateTime(anchor.year, anchor.month),
  };
  final endDate = switch (period) {
    StatsPeriod.today => anchor,
    StatsPeriod.week => anchor,
    StatsPeriod.month => DateTime(anchor.year, anchor.month + 1, 0),
  };
  final day = _day(startDate, completedCount: completedCount);

  return PeriodStatsReport(
    startDate: startDate,
    endDate: endDate,
    days: [day],
    overallProgress: day.overallProgress,
    activeDays: 1,
    totalDays: 1,
    completedCount: day.completedCount,
    targetCount: day.targetCount,
    partialCount: 0,
    missedCount: 0,
    currentStreak: 0,
    bestStreak: 0,
    sectionProgress: const {'prayer': 1.0},
    hasMeaningfulStatsData: true,
  );
}

CalendarDaySummary _day(DateTime date, {int completedCount = 1}) {
  return CalendarDaySummary(
    date: date,
    overallProgress: 1,
    completedCount: completedCount,
    targetCount: 2,
    partialCount: 0,
    missedCount: 0,
    notMarkedCount: 0,
    prayerCompletedCount: completedCount,
    prayerTargetCount: 2,
    prayerScore: 1,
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
    hasAnyActivity: true,
    hasAnyRecord: true,
    hasPrivateReflection: false,
  );
}

PartnerConnectionStatus _statusWithAcceptedFriend() {
  return PartnerConnectionStatus(
    acceptedFriends: [
      PartnerConnection(
        id: 'connection-1',
        requesterId: 'friend-user',
        receiverId: 'current-user',
        partnerUserId: 'friend-user',
        partnerEmail: 'friend@example.com',
        status: 'accepted',
        createdAt: DateTime(2026, 6, 1),
        updatedAt: DateTime(2026, 6, 1),
        direction: PartnerConnectionDirection.incoming,
      ),
    ],
    incomingRequests: const [],
    outgoingRequests: const [],
  );
}

class _PublishedSnapshot {
  const _PublishedSnapshot({
    required this.period,
    required this.summaryDate,
    required this.payload,
  });

  final StatsPeriod period;
  final DateTime summaryDate;
  final Map<String, dynamic> payload;
}
