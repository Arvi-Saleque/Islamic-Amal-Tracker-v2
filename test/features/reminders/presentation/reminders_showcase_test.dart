import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_scope.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/widgets/reminders_showcase.dart';

void main() {
  final testTheme = AppTheme.fromPreset(AppThemePreset.iamLight);

  group('RemindersShowcase configuration', () {
    testWidgets('English configuration has exact 8 steps', (tester) async {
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

      final config = RemindersShowcase.config(testContext);

      expect(config.tourId, ShowcaseTourId.reminders);
      expect(config.steps.length, 8);
      expect(config.steps.map((s) => s.key), [
        RemindersShowcase.tabsKey,
        RemindersShowcase.timelineKey,
        RemindersShowcase.presetsKey,
        RemindersShowcase.coreRemindersKey,
        RemindersShowcase.strongAlarmKey,
        RemindersShowcase.customReminderKey,
        RemindersShowcase.permissionsKey,
        RemindersShowcase.testDeliveryKey,
      ]);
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

      final config = RemindersShowcase.config(testContext);
      expect(config.steps.length, 8);
      expect(config.steps[0].title.isNotEmpty, isTrue);
      expect(config.steps[1].title.isNotEmpty, isTrue);
    });
  });

  group('RemindersShowcase mounting across IndexedStack tabs', () {
    testWidgets(
      'All 8 target wrappers remain mounted across tabs in IndexedStack',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: testTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: IamShowcaseScope(
              child: Scaffold(
                body: Builder(
                  builder: (context) {
                    return IndexedStack(
                      index: 0,
                      children: [
                        // Tab 0: Today
                        Column(
                          children: [
                            RemindersShowcase.buildTabsTarget(
                              context: context,
                              child: const Text('Tabs'),
                            ),
                            RemindersShowcase.buildTimelineTarget(
                              context: context,
                              child: const Text('Timeline'),
                            ),
                          ],
                        ),
                        // Tab 1: Manage
                        Column(
                          children: [
                            RemindersShowcase.buildPresetsTarget(
                              context: context,
                              child: const Text('Presets'),
                            ),
                            RemindersShowcase.buildCoreRemindersTarget(
                              context: context,
                              child: const Text('Core'),
                            ),
                            RemindersShowcase.buildStrongAlarmTarget(
                              context: context,
                              child: const Text('Strong Alarm'),
                            ),
                            RemindersShowcase.buildCustomReminderTarget(
                              context: context,
                              child: const Text('Custom'),
                            ),
                          ],
                        ),
                        // Tab 2: Setup
                        Column(
                          children: [
                            RemindersShowcase.buildPermissionsTarget(
                              context: context,
                              child: const Text('Permissions'),
                            ),
                            RemindersShowcase.buildTestDeliveryTarget(
                              context: context,
                              child: const Text('Test Delivery'),
                            ),
                          ],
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

        // Verify all 8 keys are mounted simultaneously in the widget tree thanks to IndexedStack
        expect(RemindersShowcase.tabsKey.currentContext, isNotNull);
        expect(RemindersShowcase.timelineKey.currentContext, isNotNull);
        expect(RemindersShowcase.presetsKey.currentContext, isNotNull);
        expect(RemindersShowcase.coreRemindersKey.currentContext, isNotNull);
        expect(RemindersShowcase.strongAlarmKey.currentContext, isNotNull);
        expect(RemindersShowcase.customReminderKey.currentContext, isNotNull);
        expect(RemindersShowcase.permissionsKey.currentContext, isNotNull);
        expect(RemindersShowcase.testDeliveryKey.currentContext, isNotNull);
      },
    );
  });
}
