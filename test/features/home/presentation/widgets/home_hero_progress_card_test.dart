import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/widgets/home_hero_progress_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_dashboard_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';

void main() {
  Widget createWidget({
    required AsyncValue<double> overallProgress,
    required AsyncValue<double?> yesterdayProgress,
  }) {
    return ProviderScope(
      overrides: [
        homeOverallProgressProvider.overrideWithValue(overallProgress),
        yesterdayProgressProvider.overrideWithValue(yesterdayProgress),
        homeTodayCompletedStepsProvider.overrideWithValue(null),
        homePrayerSummaryProvider.overrideWithValue(
          const AsyncValue.data(
            HomePrayerSummary(completed: 0, total: 0, prayers: []),
          ),
        ),
        homeAmalSummaryProvider.overrideWithValue(
          const AsyncValue.data(
            HomeAmalSummary(
              completed: 0,
              partial: 0,
              total: 0,
              topItems: [],
              allPendingItems: [],
              extraPendingCount: 0,
            ),
          ),
        ),
        homeDhikrSummaryProvider.overrideWithValue(
          const AsyncValue.data(
            HomeDhikrSummary(
              completedCount: 0,
              totalCount: 0,
              completedItems: 0,
              totalItems: 0,
              topActiveItems: [],
              allPendingItems: [],
            ),
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: HomeHeroProgressCard()),
      ),
    );
  }

  group('HomeHeroProgressCard Yesterday Comparison', () {
    testWidgets('yesterday null -> no trend badge', (tester) async {
      await tester.pumpWidget(
        createWidget(
          overallProgress: const AsyncValue.data(0.5),
          yesterdayProgress: const AsyncValue.data(null),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home-progress-trend-badge')), findsNothing);
    });

    testWidgets('yesterday loading -> no trend badge', (tester) async {
      await tester.pumpWidget(
        createWidget(
          overallProgress: const AsyncValue.data(0.5),
          yesterdayProgress: const AsyncValue.loading(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home-progress-trend-badge')), findsNothing);
    });

    testWidgets('yesterday error -> no trend badge', (tester) async {
      await tester.pumpWidget(
        createWidget(
          overallProgress: const AsyncValue.data(0.5),
          yesterdayProgress: const AsyncValue.error('error', StackTrace.empty),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home-progress-trend-badge')), findsNothing);
    });

    testWidgets('equal valid progress produces neutral behavior', (
      tester,
    ) async {
      await tester.pumpWidget(
        createWidget(
          overallProgress: const AsyncValue.data(0.5),
          yesterdayProgress: const AsyncValue.data(0.5),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('home-progress-trend-badge')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home-progress-trend-neutral')),
        findsOneWidget,
      );
      expect(
        find.text('0% '),
        findsOneWidget,
      ); // Note the space in the UI implementation: "% "
    });

    testWidgets(
      'positive difference produces correct direction and percentage',
      (tester) async {
        await tester.pumpWidget(
          createWidget(
            overallProgress: const AsyncValue.data(0.75),
            yesterdayProgress: const AsyncValue.data(0.50),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('home-progress-trend-badge')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('home-progress-trend-up')), findsOneWidget);
        expect(find.text('25% '), findsOneWidget);
      },
    );

    testWidgets(
      'negative difference produces correct direction and percentage',
      (tester) async {
        await tester.pumpWidget(
          createWidget(
            overallProgress: const AsyncValue.data(0.25),
            yesterdayProgress: const AsyncValue.data(0.50),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('home-progress-trend-badge')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('home-progress-trend-down')),
          findsOneWidget,
        );
        expect(find.text('25% '), findsOneWidget);
      },
    );
  });
}
