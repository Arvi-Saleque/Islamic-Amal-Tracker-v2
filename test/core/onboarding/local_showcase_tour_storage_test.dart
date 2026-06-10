import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:islamic_amal_tracker_v2/src/core/onboarding/data/local_showcase_tour_storage.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';

void main() {
  late LocalShowcaseTourStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = LocalShowcaseTourStorage(prefs);
  });

  group('LocalShowcaseTourStorage', () {
    test('default tour is not completed', () async {
      final isCompleted = await storage.isTourCompleted(ShowcaseTourId.home);
      expect(isCompleted, isFalse);
    });

    test('markTourCompleted works', () async {
      await storage.markTourCompleted(ShowcaseTourId.home);
      final isCompleted = await storage.isTourCompleted(ShowcaseTourId.home);
      expect(isCompleted, isTrue);
    });

    test('resetTour works', () async {
      await storage.markTourCompleted(ShowcaseTourId.home);
      await storage.resetTour(ShowcaseTourId.home);
      final isCompleted = await storage.isTourCompleted(ShowcaseTourId.home);
      expect(isCompleted, isFalse);
    });

    test('resetAllTours works', () async {
      await storage.markTourCompleted(ShowcaseTourId.home);
      await storage.markTourCompleted(ShowcaseTourId.prayer);
      await storage.resetAllTours();

      expect(await storage.isTourCompleted(ShowcaseTourId.home), isFalse);
      expect(await storage.isTourCompleted(ShowcaseTourId.prayer), isFalse);
    });

    test('stored onboarding version works', () async {
      var version = await storage.getStoredOnboardingVersion();
      expect(version, isNull);

      await storage.setStoredOnboardingVersion(2);
      version = await storage.getStoredOnboardingVersion();
      expect(version, 2);
    });

    test(
      'first run with no stored version should initialize without reset',
      () async {
        // shouldResetForVersion should be false when no stored version exists
        final shouldReset = await storage.shouldResetForVersion(1);
        expect(shouldReset, isFalse);
      },
    );

    test('version mismatch should reset tours', () async {
      await storage.setStoredOnboardingVersion(1);
      final shouldReset = await storage.shouldResetForVersion(2);
      expect(shouldReset, isTrue);
    });

    test('same version should not reset completed tours', () async {
      await storage.setStoredOnboardingVersion(2);
      final shouldReset = await storage.shouldResetForVersion(2);
      expect(shouldReset, isFalse);
    });

    test(
      'markAllIncompleteForNewVersion resets tours and updates version',
      () async {
        await storage.markTourCompleted(ShowcaseTourId.home);
        await storage.markAllIncompleteForNewVersion(5);

        expect(await storage.isTourCompleted(ShowcaseTourId.home), isFalse);
        expect(await storage.getStoredOnboardingVersion(), 5);
      },
    );
  });
}
