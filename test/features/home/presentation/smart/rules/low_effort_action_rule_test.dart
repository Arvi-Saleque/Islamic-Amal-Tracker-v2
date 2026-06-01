import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/rules/low_effort_action_rule.dart';

void main() {
  group('LowEffortActionRule Tests', () {
    const rule = LowEffortActionRule();
    final mockL10n = lookupAppLocalizations(const Locale('en'));
    final mockNow = DateTime(2026, 5, 30, 10, 0);

    HomeSmartContext createMockContext({
      List<HomeAmalItem> topAmalItems = const [],
      List<HomeDhikrItem> topDhikrItems = const [],
    }) {
      final totalAmal = topAmalItems.length;
      final totalDhikr = topDhikrItems.length;
      final completedAmal = topAmalItems.where((i) => i.isDone).length;
      final completedDhikr = topDhikrItems.where((i) => i.isCompleted).length;

      return HomeSmartContext(
        prayer: null,
        prayerHero: null,
        amal: HomeAmalSummary(
          completed: completedAmal,
          partial: 0,
          total: totalAmal,
          topItems: topAmalItems,
          allPendingItems: topAmalItems,
          extraPendingCount: 0,
        ),
        dhikr: HomeDhikrSummary(
          completedCount: 0,
          totalCount: 0,
          totalItems: totalDhikr,
          completedItems: completedDhikr,
          topActiveItems: topDhikrItems,
          allPendingItems: topDhikrItems,
        ),
        pendingAmalCandidates: topAmalItems,
        pendingDhikrCandidates: topDhikrItems,
        now: mockNow,
        l10n: mockL10n,
      );
    }

    test('Multiple pending items returns the smallest/easiest one', () {
      final context = createMockContext(
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: false,
            categoryName: 'Daily',
          ),
        ],
        topDhikrItems: [
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Dhikr 1',
            completedCount: 5,
            targetCount: 100,
            isCompleted: false,
          ), // 95 diff
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Dhikr 2',
            completedCount: 9,
            targetCount: 10,
            isCompleted: false,
          ), // 1 diff (EASIEST)
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.dhikr);
      expect(action.subtitle, contains('Dhikr 2'));
    });

    test('Single pending item returns null', () {
      final context = createMockContext(
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: false,
            categoryName: 'Daily',
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Completed items are ignored in count and evaluation', () {
      final context = createMockContext(
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: true,
            categoryName: 'Daily',
          ),
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Charity',
            isDone: false,
            categoryName: 'Daily',
          ),
        ],
        topDhikrItems: [
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Dhikr 1',
            completedCount: 10,
            targetCount: 10,
            isCompleted: true,
          ),
        ],
      );

      // Only 'Charity' is pending. Total pending = 1.
      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Correct destination chosen when Amal is easiest', () {
      final context = createMockContext(
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: false,
            categoryName: 'Daily',
          ),
        ],
        topDhikrItems: [
          // If diff is >= 100, rule prefers Amal over Dhikr
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Huge Dhikr',
            completedCount: 0,
            targetCount: 1000,
            isCompleted: false,
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.amal);
      expect(action.subtitle, contains('Read Quran'));
    });

    test('No pending items returns null', () {
      final context = createMockContext(
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: true,
            categoryName: 'Daily',
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });
  });
}
