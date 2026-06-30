import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_scope.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/widgets/stats_showcase.dart';

void main() {
  final testTheme = AppTheme.fromPreset(AppThemePreset.iamLight);

  group('StatsShowcase configuration', () {
    testWidgets('English configuration with owner step has exact 11 steps', (
      tester,
    ) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = StatsShowcase.config(testContext, includeOwnerStep: true);

      expect(config.tourId, ShowcaseTourId.stats);
      expect(config.steps.length, 11);
      expect(config.steps.map((s) => s.key), [
        StatsShowcase.periodKey,
        StatsShowcase.ownerSwitcherKey,
        StatsShowcase.heroKey,
        StatsShowcase.comparisonKey,
        StatsShowcase.todayKey,
        StatsShowcase.weeklyTrendKey,
        StatsShowcase.weeklyConsistencyKey,
        StatsShowcase.monthlyCalendarKey,
        StatsShowcase.monthlyPrayerKey,
        StatsShowcase.dayDetailSheetKey,
        StatsShowcase.insightKey,
      ]);
    });

    testWidgets('Configuration without owner step returns 10 steps', (
      tester,
    ) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = StatsShowcase.config(testContext, includeOwnerStep: false);
      expect(config.steps.length, 10);
      expect(config.steps.any((s) => s.key == StatsShowcase.ownerSwitcherKey), isFalse);
    });

    testWidgets('Bengali configuration returns localized titles', (
      tester,
    ) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = StatsShowcase.config(testContext, includeOwnerStep: true);
      expect(config.steps.length, 11);
      expect(config.steps[0].title.isNotEmpty, isTrue);
      expect(config.steps[1].title.isNotEmpty, isTrue);
    });
  });

  group('StatsShowcase mounting across IndexedStack modes', () {
    testWidgets('All target wrappers remain mounted across views in IndexedStack', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: IamShowcaseScope(
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  return Column(
                    children: [
                      StatsShowcase.buildPeriodTarget(
                        context: context,
                        child: const Text('Period'),
                      ),
                      StatsShowcase.buildOwnerSwitcherTarget(
                        context: context,
                        child: const Text('Owner'),
                      ),
                      StatsShowcase.buildHeroTarget(
                        context: context,
                        child: const Text('Hero'),
                      ),
                      StatsShowcase.buildDayDetailSheetTarget(
                        context: context,
                        child: const Text('Navigator'),
                      ),
                      Expanded(
                        child: IndexedStack(
                          index: 0,
                          children: [
                            // Today View
                            Column(
                              children: [
                                StatsShowcase.buildComparisonTarget(
                                  context: context,
                                  child: const Text('Comparison'),
                                ),
                                StatsShowcase.buildTodayTarget(
                                  context: context,
                                  child: const Text('Today Breakdown'),
                                ),
                              ],
                            ),
                            // Weekly View
                            Column(
                              children: [
                                StatsShowcase.buildWeeklyTrendTarget(
                                  context: context,
                                  child: const Text('Weekly Trend'),
                                ),
                                StatsShowcase.buildWeeklyConsistencyTarget(
                                  context: context,
                                  child: const Text('Weekly Consistency'),
                                ),
                              ],
                            ),
                            // Monthly View
                            Column(
                              children: [
                                StatsShowcase.buildMonthlyCalendarTarget(
                                  context: context,
                                  child: const Text('Monthly Calendar'),
                                ),
                                StatsShowcase.buildMonthlyPrayerTarget(
                                  context: context,
                                  child: const Text('Monthly Prayer'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      StatsShowcase.buildInsightTarget(
                        context: context,
                        child: const Text('Insight'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(StatsShowcase.periodKey.currentContext, isNotNull);
      expect(StatsShowcase.ownerSwitcherKey.currentContext, isNotNull);
      expect(StatsShowcase.heroKey.currentContext, isNotNull);
      expect(StatsShowcase.comparisonKey.currentContext, isNotNull);
      expect(StatsShowcase.todayKey.currentContext, isNotNull);
      expect(StatsShowcase.weeklyTrendKey.currentContext, isNotNull);
      expect(StatsShowcase.weeklyConsistencyKey.currentContext, isNotNull);
      expect(StatsShowcase.monthlyCalendarKey.currentContext, isNotNull);
      expect(StatsShowcase.monthlyPrayerKey.currentContext, isNotNull);
      expect(StatsShowcase.dayDetailSheetKey.currentContext, isNotNull);
      expect(StatsShowcase.insightKey.currentContext, isNotNull);
    });
  });
}
