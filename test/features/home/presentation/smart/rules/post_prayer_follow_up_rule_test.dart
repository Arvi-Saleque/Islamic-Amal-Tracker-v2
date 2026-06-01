import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/rules/post_prayer_follow_up_rule.dart';

void main() {
  group('PostPrayerFollowUpRule Tests', () {
    const rule = PostPrayerFollowUpRule();
    final mockNow = DateTime(2026, 5, 30, 15, 0);
    final mockL10n = lookupAppLocalizations(const Locale('en'));

    HomeSmartContext createMockContext({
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
        prayerHero: const HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: HomePrayerSummary(completed: 0, total: 1, prayers: []),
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
        now: mockNow,
        l10n: mockL10n,
      );
    }

    test(
      'Recently completed prayer + pending linked routine returns action',
      () {
        final context = createMockContext(
          prayers: [
            HomePrayerItem(
              type: HomePrayerType.fajr,
              status: FardStatus.prayed,
              isJumuah: false,
              completedAt: mockNow.subtract(const Duration(minutes: 10)),
            ),
          ],
          topAmalItems: [
            const HomeAmalItem(
              id: 'test_amal_id',
              trackerType: TrackerType.boolean,
              name: 'Morning Routine',
              isDone: false,
              categoryName: 'Morning',
            ),
          ],
        );

        final action = rule.evaluate(context);

        expect(action, isNotNull);
        expect(action!.destination, HomeSmartActionDestination.amal);
        expect(action.title, equals(mockL10n.homeSmartPostPrayerTitle));
      },
    );

    test('Prayer completed long ago returns null', () {
      final context = createMockContext(
        prayers: [
          HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.prayed,
            isJumuah: false,
            completedAt: mockNow.subtract(
              const Duration(minutes: 40),
            ), // Beyond 30 min config
          ),
        ],
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Morning Routine',
            isDone: false,
            categoryName: 'Morning',
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Linked item completed returns null', () {
      final context = createMockContext(
        prayers: [
          HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.prayed,
            isJumuah: false,
            completedAt: mockNow.subtract(const Duration(minutes: 5)),
          ),
        ],
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Morning Routine',
            isDone: true,
            categoryName: 'Morning',
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Chooses correct destination', () {
      final contextDhikr = createMockContext(
        prayers: [
          HomePrayerItem(
            type: HomePrayerType.asr,
            status: FardStatus.prayed,
            isJumuah: false,
            completedAt: mockNow.subtract(const Duration(minutes: 5)),
          ),
        ],
        topDhikrItems: [
          const HomeDhikrItem(
            id: 'test_dhikr_id',
            trackerType: TrackerType.counter,
            name: 'Afternoon Azkar',
            completedCount: 0,
            targetCount: 10,
            isCompleted: false,
          ),
        ],
      );

      final action = rule.evaluate(contextDhikr);
      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.dhikr);
    });

    test('Does not trigger if no recent completed prayer exists', () {
      final context = createMockContext(
        prayers: [
          const HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.missed,
            isJumuah: false,
            completedAt: null,
          ),
        ],
        topAmalItems: [
          const HomeAmalItem(
            id: 'test_amal_id',
            trackerType: TrackerType.boolean,
            name: 'Morning Routine',
            isDone: false,
            categoryName: 'Morning',
          ),
        ],
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });
  });
}
