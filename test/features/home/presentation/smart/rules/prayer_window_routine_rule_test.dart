import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/rules/prayer_window_routine_rule.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';

void main() {
  group('PrayerWindowRoutineRule Tests', () {
    const rule = PrayerWindowRoutineRule();
    final mockNow = DateTime(2026, 5, 30, 15, 0); // Not heavily used here
    final mockL10n = lookupAppLocalizations(const Locale('en'));

    HomeSmartContext createMockContext({
      PrayerWindowType? currentWindowType = PrayerWindowType.fajr,
      List<HomeAmalItem> topAmalItems = const [],
      List<HomeDhikrItem> topDhikrItems = const [],
    }) {
      return HomeSmartContext(
        prayer: null,
        prayerHero: HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: const HomePrayerSummary(completed: 0, total: 1, prayers: []),
          currentWindowType: currentWindowType,
          currentWindowEnd: mockNow.add(
            const Duration(hours: 2),
          ), // Not ending soon
        ),
        amal: HomeAmalSummary(
          completed: 0,
          partial: 0,
          total: topAmalItems.length,
          topItems: topAmalItems,
          extraPendingCount: 0,
          allPendingItems: topAmalItems,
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
        now: mockNow,
        l10n: mockL10n,
      );
    }

    test('Fajr active + pending morning item returns action', () {
      final context = createMockContext(
        currentWindowType: PrayerWindowType.fajr,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: false,
            categoryName: 'Morning Routine',
          ),
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.amal);
      expect(action.title, contains('After Fajr'));
    });

    test('Fajr active + morning item completed returns null', () {
      final context = createMockContext(
        currentWindowType: PrayerWindowType.fajr,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Read Quran',
            isDone: true,
            categoryName: 'Morning Routine',
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Evening window + pending evening item returns action', () {
      final context = createMockContext(
        currentWindowType: PrayerWindowType.asr,
        topDhikrItems: [
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Afternoon Azkar',
            completedCount: 0,
            targetCount: 100,
            isCompleted: false,
          ),
        ],
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.dhikr);
      expect(action.title, contains('After Asr'));
    });

    test('Chooses correct destination based on item type', () {
      // Test Amal (Before Sleep)
      final contextAmal = createMockContext(
        currentWindowType: PrayerWindowType.isha,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Surah Mulk',
            isDone: false,
            categoryName: 'Before Sleep',
          ),
        ],
      );
      final actionAmal = rule.evaluate(contextAmal);
      expect(actionAmal?.destination, HomeSmartActionDestination.amal);
      expect(actionAmal?.title, contains('Before Sleep'));

      // Test Dhikr (After Isha)
      final contextDhikr = createMockContext(
        currentWindowType: PrayerWindowType.isha,
        topDhikrItems: [
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Isha Azkar',
            completedCount: 0,
            targetCount: 100,
            isCompleted: false,
          ),
        ],
      );
      final actionDhikr = rule.evaluate(contextDhikr);
      expect(actionDhikr?.destination, HomeSmartActionDestination.dhikr);
      expect(
        actionDhikr?.title,
        contains('After Isha'),
      ); // Since Night Azkar matches 'night', but let's check hasPendingAfterIshaRoutine logic.
    });

    test('Does not crash if routineSlot is missing or unmapped', () {
      final context = createMockContext(
        currentWindowType: PrayerWindowType.fajr,
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Unknown Item',
            isDone: false,
          ), // No category
        ],
        topDhikrItems: [
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Unknown Dhikr',
            completedCount: 0,
            targetCount: 10,
            isCompleted: false,
          ), // Random name
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull); // Doesn't crash, safely returns null
    });
  });
}
