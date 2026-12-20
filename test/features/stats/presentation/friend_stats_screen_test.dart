import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_date_utils.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_models.dart'
    as partner;
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/stats_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/widgets/stats_showcase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A friend's day: 4 of 5 prayers, the rest left at zero.
partner.PartnerStatsSnapshot _snapshot(DateTime date) {
  final day = CalendarDaySummary(
    date: date,
    overallProgress: 0.8,
    completedCount: 4,
    targetCount: 5,
    partialCount: 0,
    missedCount: 1,
    notMarkedCount: 0,
    prayerCompletedCount: 4,
    prayerTargetCount: 5,
    prayerScore: 0.8,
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
  final report = PeriodStatsReport(
    startDate: date,
    endDate: date,
    days: [day],
    overallProgress: 0.8,
    activeDays: 1,
    totalDays: 1,
    completedCount: 4,
    targetCount: 5,
    partialCount: 0,
    missedCount: 1,
    currentStreak: 1,
    bestStreak: 1,
    sectionProgress: const {'prayer': 0.8},
    hasMeaningfulStatsData: true,
  );
  return partner.PartnerStatsSnapshot(
    partnerUserId: 'friend-user-id',
    partnerDisplayName: 'Saif',
    partnerEmail: 'friend@example.com',
    period: partner.StatsPeriod.today,
    summaryDate: date,
    payloadJson: safeStatsSnapshotPayload(
      period: StatsViewMode.today,
      report: report,
    ),
    updatedAt: date,
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a friend\'s stats open on their own page with no tour keys', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final today = AppDateUtils.dateOnly(DateTime.now());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statsPartnerSnapshotProvider.overrideWith(
            (ref, request) async => _snapshot(today),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          // The Stats page's tour key on screen too, as when Stats stays
          // open in its tab: the friend's page must not reuse it.
          home: Column(
            children: [
              SizedBox(height: 1, child: Container(key: StatsShowcase.heroKey)),
              const Expanded(
                child: FriendStatsScreen(
                  friendUserId: 'friend-user-id',
                  friendName: 'Saif',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.friendStatsTitle('Saif')), findsOneWidget);
    expect(find.byType(StatsShowcaseOff), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
