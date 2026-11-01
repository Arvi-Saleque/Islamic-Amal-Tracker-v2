import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/routine_showcase.dart';

void main() {
  group('RoutineShowcase Tests', () {
    testWidgets('config has expected 9 steps and correct ID in English', (
      tester,
    ) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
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

      final config = RoutineShowcase.config(testContext);
      expect(config.tourId, equals(ShowcaseTourId.routine));
      expect(config.steps.length, equals(9));

      final l10n = AppLocalizations.of(testContext);
      expect(config.steps.map((step) => step.title), [
        l10n.showcaseRoutineSummaryTitle,
        l10n.showcaseRoutineNewTimeTitle,
        l10n.showcaseRoutineNudgeTitle,
        l10n.showcaseRoutineSlotHeaderTitle,
        l10n.routineShowcaseAmalTitle,
        l10n.routineShowcaseDhikrTitle,
        l10n.routineShowcaseReadingTitle,
        l10n.routineShowcaseDuaTitle,
        l10n.showcaseRoutineAddTaskTitle,
      ]);
    });

    testWidgets('config has expected 9 localized Bengali steps', (
      tester,
    ) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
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

      final config = RoutineShowcase.config(testContext);
      expect(config.tourId, equals(ShowcaseTourId.routine));
      expect(config.steps.length, equals(9));

      final l10n = AppLocalizations.of(testContext);
      expect(config.steps.map((step) => step.title), [
        l10n.showcaseRoutineSummaryTitle,
        l10n.showcaseRoutineNewTimeTitle,
        l10n.showcaseRoutineNudgeTitle,
        l10n.showcaseRoutineSlotHeaderTitle,
        l10n.routineShowcaseAmalTitle,
        l10n.routineShowcaseDhikrTitle,
        l10n.routineShowcaseReadingTitle,
        l10n.routineShowcaseDuaTitle,
        l10n.showcaseRoutineAddTaskTitle,
      ]);
    });
  });
}
