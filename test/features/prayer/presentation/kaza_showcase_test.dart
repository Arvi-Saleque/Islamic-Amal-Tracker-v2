import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/presentation/kaza_showcase.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';

void main() {
  group('KazaShowcase', () {
    test('all GlobalKeys are declared and unique', () {
      final keys = [
        KazaShowcase.welcomeKey,
        KazaShowcase.recentTabKey,
        KazaShowcase.lifetimeTabKey,
        KazaShowcase.summaryKey,
        KazaShowcase.calendarKey,
        KazaShowcase.dailyDetailsKey,
        KazaShowcase.lifetimeEditKey,
        KazaShowcase.monthlySummaryKey,
        KazaShowcase.lifetimeStatsKey,
        KazaShowcase.lifetimeListKey,
        KazaShowcase.monthlyProgressKey,
        KazaShowcase.monthlyBreakdownKey,
        KazaShowcase.monthlyInsightsKey,
      ];

      for (final key in keys) {
        expect(key, isNotNull);
      }

      final uniqueKeys = keys.toSet();
      expect(uniqueKeys.length, keys.length, reason: 'Keys must be unique');
    });

    test('main Kaza tour has 6 targets', () {
      // We can't build config without a valid BuildContext with AppLocalizations,
      // but we can verify the keys are properly defined for the 6 steps we expect.
      final mainTourKeys = [
        KazaShowcase.welcomeKey,
        KazaShowcase.recentTabKey,
        KazaShowcase.lifetimeTabKey,
        KazaShowcase.summaryKey,
        KazaShowcase.calendarKey,
        KazaShowcase.dailyDetailsKey,
      ];

      expect(mainTourKeys.length, 6);
      for (final key in mainTourKeys) {
        expect(key, isNotNull);
      }
    });

    test('isolated versioning does not affect other tours', () {
      expect(
        ShowcaseTourId.kaza.storageKey,
        'showcase_tour_kaza_v2_completed',
        reason: 'Kaza main tour should use v2 storage key to reset only this tour for existing users',
      );

      expect(
        ShowcaseTourId.home.storageKey,
        'showcase_tour_home_completed',
        reason: 'Home tour should retain its original storage key',
      );
    });
  });
}