import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/data/local_showcase_tour_storage.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_config.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_step.dart';

void main() {
  late LocalShowcaseTourStorage storage;
  late ShowcaseTourController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = LocalShowcaseTourStorage(prefs);
    controller = ShowcaseTourController(
      storage: storage,
      enableAutoStart: true,
    );
  });

  group('ShowcaseTourController', () {
    test('shouldAutoStart returns true for incomplete tour', () async {
      final result = await controller.shouldAutoStart(ShowcaseTourId.home);
      expect(result, isTrue);
    });

    test('shouldAutoStart returns false for completed tour', () async {
      await storage.markTourCompleted(ShowcaseTourId.home);
      final result = await controller.shouldAutoStart(ShowcaseTourId.home);
      expect(result, isFalse);
    });

    test('completeTour marks completed', () async {
      await controller.completeTour(ShowcaseTourId.home);
      final isCompleted = await storage.isTourCompleted(ShowcaseTourId.home);
      expect(isCompleted, isTrue);
    });

    test('skipTour marks completed when markCompletedOnSkip is true', () async {
      await controller.skipTour(ShowcaseTourId.home, markCompleted: true);
      final isCompleted = await storage.isTourCompleted(ShowcaseTourId.home);
      expect(isCompleted, isTrue);
    });

    test(
      'skipTour does not mark completed when markCompletedOnSkip is false',
      () async {
        await controller.skipTour(ShowcaseTourId.home, markCompleted: false);
        final isCompleted = await storage.isTourCompleted(ShowcaseTourId.home);
        expect(isCompleted, isFalse);
      },
    );

    test(
      'shouldAutoStart handles version mismatch and resets completed tours',
      () async {
        await storage.setStoredOnboardingVersion(-1); // Force a mismatch
        await storage.markTourCompleted(ShowcaseTourId.home);

        final result = await controller.shouldAutoStart(ShowcaseTourId.home);
        expect(
          result,
          isTrue,
          reason:
              'Tour should be auto-started because version mismatch reset it',
        );

        final newVersion = await storage.getStoredOnboardingVersion();
        expect(newVersion, isNot(-1));
      },
    );

    test(
      'showcaseAutoStartEnabledProvider false prevents auto-start',
      () async {
        final disabledController = ShowcaseTourController(
          storage: storage,
          enableAutoStart: false,
        );
        final result = await disabledController.shouldAutoStart(
          ShowcaseTourId.home,
        );
        expect(result, isFalse);
      },
    );

    test('resetTour allows showing again', () async {
      await controller.completeTour(ShowcaseTourId.home);
      await controller.resetTour(ShowcaseTourId.home);
      final result = await controller.shouldAutoStart(ShowcaseTourId.home);
      expect(result, isTrue);
    });

    test('resetAllTours clears all completions', () async {
      await controller.completeTour(ShowcaseTourId.home);
      await controller.completeTour(ShowcaseTourId.prayer);
      await controller.resetAllTours();
      expect(await controller.shouldAutoStart(ShowcaseTourId.home), isTrue);
      expect(await controller.shouldAutoStart(ShowcaseTourId.prayer), isTrue);
    });

    testWidgets('startTourIfNeeded does not start when steps list is empty', (
      tester,
    ) async {
      await tester.pumpWidget(Container());
      const config = ShowcaseTourConfig(tourId: ShowcaseTourId.home, steps: []);

      // Context is invalid but it shouldn't matter since it exits early
      await controller.startTourIfNeeded(
        tester.element(find.byType(Container)),
        config,
      );
      expect(await storage.isTourCompleted(ShowcaseTourId.home), isFalse);
    });

    testWidgets('startTourIfNeeded does not start duplicate tour', (
      tester,
    ) async {
      await tester.pumpWidget(Container());
      final config = ShowcaseTourConfig(
        tourId: ShowcaseTourId.home,
        steps: [
          ShowcaseTourStep(
            key: GlobalKey(),
            title: 'Test',
            description: 'Test',
          ),
        ],
      );

      // We just call startTour which adds to _activeTours
      await controller.startTour(
        tester.element(find.byType(Container)),
        config,
      );

      // Before post frame callback, it's active so shouldAutoStart is false
      final result = await controller.shouldAutoStart(ShowcaseTourId.home);
      expect(result, isFalse);
    });
  });
}
