import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/rules/routine_slot_intelligence_rule.dart';

void main() {
  group('RoutineSlotIntelligenceRule Tests', () {
    const rule = RoutineSlotIntelligenceRule();
    final mockL10n = lookupAppLocalizations(const Locale('en'));

    HomeSmartContext createMockContext({
      required DateTime now,
      PrayerWindowType? windowType,
      List<HomeAmalItem> topAmalItems = const [],
      List<HomeDhikrItem> topDhikrItems = const [],
    }) {
      return HomeSmartContext(
        prayer: null,
        prayerHero: HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: const HomePrayerSummary(completed: 0, total: 0, prayers: []),
          currentWindowType: windowType,
        ),
        amal: HomeAmalSummary(
          completed: 0,
          partial: 0,
          total: topAmalItems.length,
          topItems: topAmalItems,
          allPendingItems: topAmalItems,
          extraPendingCount: 0,
        ),
        dhikr: HomeDhikrSummary(
          completedCount: 0,
          totalCount: 0,
          totalItems: topDhikrItems.length,
          completedItems: topDhikrItems.where((i) => i.isCompleted).length,
          topActiveItems: topDhikrItems,
          allPendingItems: topDhikrItems,
        ),
        pendingAmalCandidates: topAmalItems.where((i) => !i.isDone).toList(),
        pendingDhikrCandidates: topDhikrItems
            .where((i) => !i.isCompleted)
            .toList(),
        now: now,
        l10n: mockL10n,
      );
    }

    test('Morning slot + pending item returns action', () {
      final now = DateTime(2026, 5, 30, 8, 0); // Saturday 8 AM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.ishraq,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Morning Azkar',
            isDone: false,
            categoryName: 'Morning',
          ),
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.amal);
      expect(
        action.title,
        equals(
          mockL10n.homeSmartRoutineSlotTitle(mockL10n.routineSlotAfterFajr),
        ),
      );
    });

    test('Before-sleep slot + pending item returns action', () {
      final now = DateTime(2026, 5, 30, 23, 0); // Saturday 11 PM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.isha,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Dua Before Sleep',
            isDone: false,
            categoryName: 'Sleep',
          ),
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(
        action!.title,
        equals(
          mockL10n.homeSmartRoutineSlotTitle(mockL10n.routineSlotBeforeSleep),
        ),
      );
    });

    test('After-Isha slot + pending item returns action', () {
      final now = DateTime(2026, 5, 30, 20, 30); // Saturday 8:30 PM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.isha,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Surah Mulk',
            isDone: false,
            categoryName: 'Isha',
          ),
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(
        action!.title,
        equals(
          mockL10n.homeSmartRoutineSlotTitle(mockL10n.routineSlotAfterIsha),
        ),
      );
    });

    test('Friday slot + pending item returns action on Friday', () {
      final now = DateTime(2026, 5, 29, 10, 0); // Friday 10 AM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.chasht,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Surah Kahf',
            isDone: false,
            categoryName: 'Friday Sunnah',
          ),
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      // 'Friday' comes first in slots if it's Friday, so it will match 'Friday' keywords first!
      expect(
        action!.title,
        equals(mockL10n.homeSmartRoutineSlotTitle(mockL10n.routineSlotFriday)),
      );
    });

    test('Completed item is ignored', () {
      final now = DateTime(2026, 5, 30, 8, 0); // Saturday 8 AM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.ishraq,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Morning Azkar',
            isDone: true,
            categoryName: 'Morning',
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Generic item without routineSlot is not selected', () {
      final now = DateTime(2026, 5, 30, 8, 0); // Saturday 8 AM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.ishraq,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_1',
            trackerType: TrackerType.boolean,
            name: 'Give Charity',
            isDone: false,
            categoryName: 'General',
          ),
          const HomeAmalItem(
            id: 'test_amal_2',
            trackerType: TrackerType.boolean,
            name: 'Morning Azkar',
            isDone: false,
            categoryName: 'Morning',
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNotNull);
      // Ensure it skipped 'Give Charity' and selected 'Morning Azkar'
      expect(
        action!.subtitle,
        equals(mockL10n.homeSmartRoutineSlotSubtitle('Morning azkar')),
      );
    });

    test('Can select candidate items that are not in dashboard topItems', () {
      final now = DateTime(2026, 5, 30, 8, 0); // Saturday 8 AM

      // We manually construct the context to simulate an item that is NOT in topItems but IS in candidates
      final context = HomeSmartContext(
        prayer: null,
        prayerHero: const HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: HomePrayerSummary(completed: 0, total: 0, prayers: []),
          currentWindowType: PrayerWindowType.ishraq,
        ),
        amal: const HomeAmalSummary(
          completed: 0,
          partial: 0,
          total: 5,
          topItems: [
            HomeAmalItem(
              id: '1',
              trackerType: TrackerType.boolean,
              name: 'General 1',
              isDone: false,
            ),
            HomeAmalItem(
              id: '2',
              trackerType: TrackerType.boolean,
              name: 'General 2',
              isDone: false,
            ),
            HomeAmalItem(
              id: '3',
              trackerType: TrackerType.boolean,
              name: 'General 3',
              isDone: false,
            ),
          ],
          allPendingItems: [
            HomeAmalItem(
              id: '1',
              trackerType: TrackerType.boolean,
              name: 'General 1',
              isDone: false,
            ),
            HomeAmalItem(
              id: '2',
              trackerType: TrackerType.boolean,
              name: 'General 2',
              isDone: false,
            ),
            HomeAmalItem(
              id: '3',
              trackerType: TrackerType.boolean,
              name: 'General 3',
              isDone: false,
            ),
            HomeAmalItem(
              id: 'test_amal_4',
              trackerType: TrackerType.boolean,
              name: 'Morning Azkar',
              isDone: false,
              categoryName: 'Morning',
            ),
          ],
          extraPendingCount: 1,
        ),
        dhikr: const HomeDhikrSummary(
          completedCount: 0,
          totalCount: 0,
          totalItems: 0,
          completedItems: 0,
          topActiveItems: [],
          allPendingItems: [],
        ),
        pendingAmalCandidates: const [
          HomeAmalItem(
            id: '1',
            trackerType: TrackerType.boolean,
            name: 'General 1',
            isDone: false,
          ),
          HomeAmalItem(
            id: '2',
            trackerType: TrackerType.boolean,
            name: 'General 2',
            isDone: false,
          ),
          HomeAmalItem(
            id: '3',
            trackerType: TrackerType.boolean,
            name: 'General 3',
            isDone: false,
          ),
          HomeAmalItem(
            id: 'test_amal_4',
            trackerType: TrackerType.boolean,
            name: 'Morning Azkar',
            isDone: false,
            categoryName: 'Morning',
          ),
        ],
        pendingDhikrCandidates: const [],
        now: now,
        l10n: mockL10n,
      );

      final action = rule.evaluate(context);
      expect(action, isNotNull);
      // It should still find the Morning Azkar item even though it's the 4th item (not in topItems)
      expect(
        action!.subtitle,
        equals(mockL10n.homeSmartRoutineSlotSubtitle('Morning azkar')),
      );
    });
  });
}
