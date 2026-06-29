import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/routine_showcase.dart';

void main() {
  group('RoutineShowcase Tests', () {
    testWidgets('config has expected 5 steps and correct ID in English', (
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
      expect(config.steps.length, equals(5));

      expect(config.steps[0].title, equals("Today's Routine"));
      expect(config.steps[1].title, equals("Slot Filter"));
      expect(config.steps[2].title, equals("Time-based Slots"));
      expect(config.steps[3].title, equals("Routine Tasks"));
      expect(config.steps[4].title, equals("Add Task"));
    });

    testWidgets('config has expected localized Bengali descriptions without template step', (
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
      expect(config.steps.length, equals(5));

      expect(config.steps[0].title, equals("আজকের রুটিন"));
      expect(config.steps[1].title, equals("স্লট নির্বাচন"));
      expect(config.steps[2].title, equals("সময়ভিত্তিক রুটিন স্লট"));
      expect(config.steps[3].title, equals("কাজের তালিকা"));
      expect(config.steps[4].title, equals("কাজ যুক্ত করুন"));
    });
  });
}
