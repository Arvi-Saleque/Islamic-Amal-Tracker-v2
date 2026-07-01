import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/widgets/stats_showcase.dart';

void main() {
  final testTheme = AppTheme.fromPreset(AppThemePreset.iamLight);

  Future<BuildContext> pumpContext(WidgetTester tester) async {
    late BuildContext context;

    await tester.pumpWidget(
      MaterialApp(
        theme: testTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (value) {
            context = value;
            return const SizedBox();
          },
        ),
      ),
    );

    return context;
  }

  testWidgets('Today guide contains the complete Today target sequence', (
    tester,
  ) async {
    final context = await pumpContext(tester);

    final config = StatsShowcase.config(
      context,
      tab: StatsShowcaseTab.today,
      includeOwnerStep: true,
    );

    expect(config.tourId, ShowcaseTourId.stats);
    expect(config.steps.map((step) => step.key), <GlobalKey>[
      StatsShowcase.periodKey,
      StatsShowcase.ownerSwitcherKey,
      StatsShowcase.dayDetailSheetKey,
      StatsShowcase.heroKey,
      StatsShowcase.comparisonKey,
      StatsShowcase.todayKey,
      StatsShowcase.insightKey,
    ]);
  });

  testWidgets('Week guide contains shared and weekly targets', (tester) async {
    final context = await pumpContext(tester);

    final config = StatsShowcase.config(
      context,
      tab: StatsShowcaseTab.week,
      includeOwnerStep: true,
    );

    expect(config.steps.map((step) => step.key), <GlobalKey>[
      StatsShowcase.periodKey,
      StatsShowcase.ownerSwitcherKey,
      StatsShowcase.dayDetailSheetKey,
      StatsShowcase.weeklyTrendKey,
      StatsShowcase.weeklyConsistencyKey,
      StatsShowcase.insightKey,
    ]);
  });

  testWidgets('Month guide contains shared and monthly targets', (
    tester,
  ) async {
    final context = await pumpContext(tester);

    final config = StatsShowcase.config(
      context,
      tab: StatsShowcaseTab.month,
      includeOwnerStep: true,
    );

    expect(config.steps.map((step) => step.key), <GlobalKey>[
      StatsShowcase.periodKey,
      StatsShowcase.ownerSwitcherKey,
      StatsShowcase.dayDetailSheetKey,
      StatsShowcase.heroKey,
      StatsShowcase.monthlyCalendarKey,
      StatsShowcase.monthlyPrayerKey,
      StatsShowcase.insightKey,
    ]);
  });

  testWidgets('All Stats guides omit owner when no friend exists', (
    tester,
  ) async {
    final context = await pumpContext(tester);

    for (final tab in StatsShowcaseTab.values) {
      final config = StatsShowcase.config(
        context,
        tab: tab,
        includeOwnerStep: false,
      );

      expect(
        config.steps.any((step) => step.key == StatsShowcase.ownerSwitcherKey),
        isFalse,
      );
    }
  });
}
