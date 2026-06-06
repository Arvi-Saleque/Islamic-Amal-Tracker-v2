import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/src/internals.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_models.dart'
    as partner;
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/stats_screen.dart';

void main() {
  testWidgets('Stats page renders my local stats when no partner exists', (
    tester,
  ) async {
    await tester.pumpWidget(
      _StatsTestApp(
        overrides: [
          selectedStatsOwnerProvider.overrideWith(_PartnerOwnerController.new),
          statsPartnerStatusProvider.overrideWith((ref) async {
            return partner.PartnerConnectionStatus.empty();
          }),
          statsPeriodProvider.overrideWith((ref, request) async {
            return _sampleReport;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Stats'), findsNothing);
    expect(find.text('Partner Stats'), findsNothing);
    expect(find.byType(StatsHeroSummaryCard), findsOneWidget);
    expect(find.text('80%'), findsWidgets);
  });

  testWidgets('partner selector appears when accepted partner exists', (
    tester,
  ) async {
    await tester.pumpWidget(
      _StatsTestApp(
        overrides: [
          statsPartnerStatusProvider.overrideWith((ref) async {
            return _acceptedStatus;
          }),
          statsPeriodProvider.overrideWith((ref, request) async {
            return _sampleReport;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Stats'), findsOneWidget);
    expect(find.text('Partner Stats'), findsOneWidget);
  });

  testWidgets('offline partner view shows internet-required message', (
    tester,
  ) async {
    await tester.pumpWidget(
      _StatsTestApp(
        overrides: [
          selectedStatsOwnerProvider.overrideWith(_PartnerOwnerController.new),
          statsPartnerStatusProvider.overrideWith((ref) async {
            return _acceptedStatus;
          }),
          statsPartnerSnapshotProvider.overrideWith((ref, request) async {
            throw const PartnerSharingException(
              'Friend stats need internet connection.',
              reason: PartnerSharingFailureReason.noInternet,
            );
          }),
          statsPeriodProvider.overrideWith((ref, request) async {
            return _sampleReport;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Friend stats need internet connection.'), findsOneWidget);
  });

  testWidgets('partner payload renders through the same StatsContent widgets', (
    tester,
  ) async {
    await tester.pumpWidget(
      _StatsTestApp(
        overrides: [
          selectedStatsOwnerProvider.overrideWith(_PartnerOwnerController.new),
          statsPartnerStatusProvider.overrideWith((ref) async {
            return _acceptedStatus;
          }),
          statsPartnerSnapshotProvider.overrideWith((ref, request) async {
            return _samplePartnerSnapshot;
          }),
          statsPeriodProvider.overrideWith((ref, request) async {
            return _sampleReport;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Viewing partner stats'), findsOneWidget);
    expect(find.byType(StatsHeroSummaryCard), findsOneWidget);
    expect(find.byType(StatsMainContent), findsOneWidget);
    expect(find.text('Partner Stats'), findsOneWidget);
  });

  test('sensitive keys are not included in published snapshot payload', () {
    final payload = safeStatsSnapshotPayload(
      period: StatsViewMode.today,
      report: _sampleReport,
    );
    final keys = _allKeys(payload).map((key) => key.toLowerCase()).toSet();

    expect(keys, isNot(contains('reflection')));
    expect(keys, isNot(contains('gunah')));
    expect(keys, isNot(contains('private_notes')));
    expect(keys, isNot(contains('note')));
    expect(keys, isNot(contains('notes')));
    expect(keys, isNot(contains('private_note')));
    expect(keys, isNot(contains('raw_logs')));
    expect(keys, isNot(contains('logs')));
    expect(keys, isNot(contains('auth')));
    expect(keys, isNot(contains('token')));
    expect(keys, isNot(contains('device_id')));
    expect(keys, isNot(contains('sync_metadata')));
    expect(keys, isNot(contains('location')));
    expect(keys, isNot(contains('settings')));
    expect(keys, isNot(contains('reminder')));
    expect(keys, isNot(contains('latitude')));
    expect(keys, isNot(contains('longitude')));
    expect(keys, isNot(contains('address')));
  });

  test('partner snapshot summary dates are normalized by period', () {
    final anchor = DateTime(2026, 6, 10);

    expect(
      normalizedPartnerStatsSummaryDate(
        mode: StatsViewMode.today,
        anchor: anchor,
      ),
      DateTime(2026, 6, 10),
    );
    expect(
      normalizedPartnerStatsSummaryDate(
        mode: StatsViewMode.week,
        anchor: anchor,
      ),
      DateTime(2026, 6, 8),
    );
    expect(
      normalizedPartnerStatsSummaryDate(
        mode: StatsViewMode.month,
        anchor: anchor,
      ),
      DateTime(2026, 6),
    );
    expect(
      normalizedPartnerStatsSummaryDate(
        mode: StatsViewMode.calendar,
        anchor: anchor,
      ),
      DateTime(2026, 6),
    );
  });
}

class _StatsTestApp extends StatelessWidget {
  const _StatsTestApp({required this.overrides});

  final List<Override> overrides;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.minimalWhite),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const StatsScreen(),
      ),
    );
  }
}

class _PartnerOwnerController extends SelectedStatsOwnerController {
  @override
  StatsOwner build() => StatsOwner.partner;
}

final _acceptedStatus = partner.PartnerConnectionStatus(
  acceptedConnection: partner.PartnerConnection(
    id: 'connection-1',
    requesterId: 'user-1',
    receiverId: 'user-2',
    partnerUserId: 'user-2',
    partnerEmail: 'friend@example.com',
    partnerDisplayName: 'Friend',
    status: 'accepted',
    createdAt: DateTime.utc(2026, 6, 6, 10),
    acceptedAt: DateTime.utc(2026, 6, 6, 10, 5),
    updatedAt: DateTime.utc(2026, 6, 6, 10, 5),
    direction: partner.PartnerConnectionDirection.accepted,
  ),
  incomingRequests: const [],
  outgoingRequests: const [],
);

final _samplePartnerSnapshot = partner.PartnerStatsSnapshot(
  partnerUserId: 'user-2',
  partnerDisplayName: 'Friend',
  partnerEmail: 'friend@example.com',
  period: partner.StatsPeriod.today,
  summaryDate: DateTime(2026, 6, 6),
  payloadJson: safeStatsSnapshotPayload(
    period: StatsViewMode.today,
    report: _sampleReport,
  ),
  updatedAt: DateTime.utc(2026, 6, 6, 12),
);

final _sampleReport = PeriodStatsReport(
  startDate: DateTime(2026, 6, 6),
  endDate: DateTime(2026, 6, 6),
  days: [_sampleDay],
  overallProgress: 0.8,
  activeDays: 1,
  totalDays: 1,
  completedCount: 4,
  targetCount: 5,
  partialCount: 1,
  missedCount: 0,
  currentStreak: 3,
  bestStreak: 7,
  sectionProgress: const {
    'prayer': 1,
    'daily_amal': 0.8,
    'dhikr': 0.6,
    'reading': 0.5,
    'reflection': 1,
    'kaza': 0,
  },
  hasMeaningfulStatsData: true,
);

final _sampleDay = CalendarDaySummary(
  date: DateTime(2026, 6, 6),
  overallProgress: 0.8,
  completedCount: 4,
  targetCount: 5,
  partialCount: 1,
  missedCount: 0,
  notMarkedCount: 0,
  prayerCompletedCount: 5,
  prayerTargetCount: 5,
  amalCompletedCount: 2,
  amalTargetCount: 3,
  dhikrCompletedTotal: 60,
  dhikrTargetTotal: 100,
  readingCompletedTotal: 5,
  readingTargetTotal: 10,
  readingCompletedPlanCount: 1,
  readingTotalPlanCount: 2,
  readingAverageProgress: 0.5,
  reflectionPositiveCount: 1,
  reflectionTotalCount: 1,
  kazaCompletedCount: 0,
  hasAnyActivity: true,
  hasAnyRecord: true,
  hasPrivateReflection: true,
);

Iterable<String> _allKeys(Object? value) sync* {
  if (value is Map) {
    for (final entry in value.entries) {
      yield entry.key.toString();
      yield* _allKeys(entry.value);
    }
  } else if (value is List) {
    for (final item in value) {
      yield* _allKeys(item);
    }
  }
}
