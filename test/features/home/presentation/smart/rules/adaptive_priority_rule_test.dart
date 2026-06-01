import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/rules/adaptive_priority_rule.dart';

void main() {
  group('AdaptivePriorityRule Tests', () {
    const rule = AdaptivePriorityRule();
    final mockL10n = lookupAppLocalizations(const Locale('en'));
    final mockNow = DateTime(2026, 5, 30, 10, 0);

    HomeSmartContext createMockContext({
      List<HomeAmalItem> topAmalItems = const [],
      List<HomeDhikrItem> topDhikrItems = const [],
      int amalTotal = 0,
      int dhikrTotal = 0,
    }) {
      final completedAmal = topAmalItems.where((i) => i.isDone).length;
      final completedDhikr = topDhikrItems.where((i) => i.isCompleted).length;

      return HomeSmartContext(
        prayer: null,
        prayerHero: null,
        amal: HomeAmalSummary(
          completed: completedAmal,
          partial: 0,
          total: amalTotal,
          topItems: topAmalItems,
          allPendingItems: topAmalItems,
          extraPendingCount: 0,
        ),
        dhikr: HomeDhikrSummary(
          completedCount: 0,
          totalCount: 0,
          totalItems: dhikrTotal,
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

    test('Rule priority is 80 to act as fallback', () {
      expect(rule.priority, equals(80));
    });

    test('Returns generic pending action when Amal is lagging', () {
      final context = createMockContext(
        amalTotal: 10, // 0 completed
        dhikrTotal:
            10, // 9 completed (simulated by having 1 incomplete dhikr below)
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
            completedCount: 0,
            targetCount: 10,
            isCompleted: false,
          ),
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.amal);
      expect(action.title, equals(mockL10n.homeSmartAdaptiveTitle));
      expect(action.subtitle, contains('Read Quran'));
    });

    test('Returns generic pending action when Dhikr is lagging', () {
      // Simulate Amal being 100% complete, but Dhikr is 0% complete
      final context = createMockContext(
        amalTotal: 10,
        dhikrTotal: 10,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: true,
            categoryName: 'Daily',
          ),
        ],
        topDhikrItems: [
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Dhikr 1',
            completedCount: 0,
            targetCount: 10,
            isCompleted: false,
          ),
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.dhikr);
      expect(action.title, equals(mockL10n.homeSmartAdaptiveTitle));
      expect(action.subtitle, contains('Dhikr 1'));
    });

    test('Returns null if all complete (pendingTotalCount == 0)', () {
      final context = createMockContext(
        amalTotal: 1,
        dhikrTotal: 1,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: true,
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

      final action = rule.evaluate(context);
      expect(action, isNull);
    });
  });
}
