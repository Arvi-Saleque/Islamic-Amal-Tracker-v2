import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_scope.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_target.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/widgets/stats_showcase.dart';

void main() {
  final testTheme = AppTheme.fromPreset(AppThemePreset.iamLight);

  testWidgets('Only the selected Stats tab target wrappers are mounted', (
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
                      tab: StatsShowcaseTab.today,
                      includeOwnerStep: false,
                      child: const Text('Period'),
                    ),
                    StatsShowcase.buildTodayTarget(
                      context: context,
                      tab: StatsShowcaseTab.today,
                      includeOwnerStep: false,
                      child: const Text('Today'),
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

    expect(tester.takeException(), isNull);
    expect(find.text('Period'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    final targets = tester
        .widgetList<IamShowcaseTarget>(find.byType(IamShowcaseTarget))
        .toList();

    expect(targets.length, 2);
    expect(targets.map((target) => target.showcaseKey).toList(), <GlobalKey>[
      StatsShowcase.periodKey,
      StatsShowcase.todayKey,
    ]);

    expect(
      targets.any(
        (target) => target.showcaseKey == StatsShowcase.weeklyTrendKey,
      ),
      isFalse,
    );
    expect(
      targets.any(
        (target) => target.showcaseKey == StatsShowcase.monthlyCalendarKey,
      ),
      isFalse,
    );
  });
}
