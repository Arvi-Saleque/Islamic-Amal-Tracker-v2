import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/rules/day_ending_completion_rule.dart';

void main() {
  group('DayEndingCompletionRule Tests', () {
    const rule = DayEndingCompletionRule();
    final mockL10n = lookupAppLocalizations(const Locale('en'));

    HomeSmartContext createMockContext({
      required DateTime now,
      PrayerWindowType? windowType,
      List<HomePrayerItem> prayers = const [],
      List<HomeAmalItem> topAmalItems = const [],
      List<HomeDhikrItem> topDhikrItems = const [],
    }) {
      return HomeSmartContext(
        prayer: HomePrayerSummary(
          completed: prayers.where((p) => p.status == FardStatus.prayed).length,
          total: 5,
          prayers: prayers,
        ),
        prayerHero: HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: const HomePrayerSummary(completed: 0, total: 5, prayers: []),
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

    test('Day ending + one pending item returns action', () {
      final now = DateTime(2026, 5, 30, 21, 30); // 9:30 PM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.isha,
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

      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.amal);
      expect(action.title, equals(mockL10n.homeSmartDayEndingTitle));
    });

    test(
      'Day ending + many pending items returns one low-effort action (Dhikr with lowest diff)',
      () {
        final now = DateTime(2026, 5, 30, 22, 0); // 10 PM
        final context = createMockContext(
          now: now,
          windowType: PrayerWindowType.isha,
          prayers: [
            const HomePrayerItem(
              type: HomePrayerType.fajr,
              status: FardStatus.prayed,
              isJumuah: false,
            ),
          ],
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
            ), // 95 left
            const HomeDhikrItem(
              id: 'test_dhikr_id',
              trackerType: TrackerType.counter,
              name: 'Dhikr 2',
              completedCount: 9,
              targetCount: 10,
              isCompleted: false,
            ), // 1 left -> easiest
          ],
        );

        final action = rule.evaluate(context);

        expect(action, isNotNull);
        expect(action!.destination, HomeSmartActionDestination.dhikr);
        expect(
          action.subtitle,
          contains('Dhikr 2'),
        ); // Should pick Dhikr 2 as easiest
      },
    );

    test('Not day ending returns null', () {
      final now = DateTime(2026, 5, 30, 14, 0); // 2 PM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.dhuhr,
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

    test('All complete returns null', () {
      final now = DateTime(2026, 5, 30, 22, 0); // 10 PM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.isha,
        prayers: [
          const HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.prayed,
            isJumuah: false,
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test(
      'Urgent current prayer is skipped (returns null for current window, handled by urgency rule)',
      () {
        final now = DateTime(2026, 5, 30, 22, 0); // 10 PM
        final context = createMockContext(
          now: now,
          windowType: PrayerWindowType.isha,
          prayers: [
            const HomePrayerItem(
              type: HomePrayerType.isha,
              status: FardStatus.notMarked,
              isJumuah: false,
            ), // Currently Isha
          ],
        );

        final action = rule.evaluate(context);
        // Since Isha is the current window, it skips it to let PrayerEndingUrgencyRule handle it.
        // With no other items, it should return null.
        expect(action, isNull);
      },
    );

    test('Prioritizes missed prayer over Dhikr', () {
      final now = DateTime(2026, 5, 30, 22, 0); // 10 PM
      final context = createMockContext(
        now: now,
        windowType: PrayerWindowType.isha,
        prayers: [
          const HomePrayerItem(
            type: HomePrayerType.asr,
            status: FardStatus.missed,
            isJumuah: false,
          ),
        ],
        topDhikrItems: [
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Dhikr 2',
            completedCount: 9,
            targetCount: 10,
            isCompleted: false,
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.prayer);
    });
  });
}
