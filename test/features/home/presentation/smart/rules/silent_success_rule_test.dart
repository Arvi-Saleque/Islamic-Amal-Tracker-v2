import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/rules/silent_success_rule.dart';

void main() {
  group('SilentSuccessRule Tests', () {
    const rule = SilentSuccessRule();
    final mockL10n = lookupAppLocalizations(const Locale('en'));
    final mockNow = DateTime(2026, 5, 30, 22, 0);

    HomeSmartContext createMockContext({
      List<HomePrayerItem> prayers = const [],
      int amalTotal = 0,
      int amalCompleted = 0,
      int dhikrTotal = 0,
      int dhikrCompleted = 0,
      bool isLoading = false,
    }) {
      if (isLoading) {
        return HomeSmartContext(
          prayer: null,
          prayerHero: null,
          amal: null,
          dhikr: null,
          pendingAmalCandidates: const [],
          pendingDhikrCandidates: const [],
          now: mockNow,
          l10n: mockL10n,
        );
      }

      return HomeSmartContext(
        prayer: HomePrayerSummary(
          completed: prayers.where((p) => p.status == FardStatus.prayed).length,
          total: prayers.length,
          prayers: prayers,
        ),
        prayerHero: null,
        amal: HomeAmalSummary(
          completed: amalCompleted,
          partial: 0,
          total: amalTotal,
          topItems: [],
          allPendingItems: [],
          extraPendingCount: 0,
        ),
        dhikr: HomeDhikrSummary(
          completedCount: 0,
          totalCount: 0,
          totalItems: dhikrTotal,
          completedItems: dhikrCompleted,
          topActiveItems: [],
          allPendingItems: [],
        ),
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        now: mockNow,
        l10n: mockL10n,
      );
    }

    test('All complete returns success action and destination is stats', () {
      final context = createMockContext(
        prayers: [
          const HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.prayed,
            isJumuah: false,
          ),
          const HomePrayerItem(
            type: HomePrayerType.dhuhr,
            status: FardStatus.prayed,
            isJumuah: false,
          ),
        ],
        amalTotal: 5,
        amalCompleted: 5,
        dhikrTotal: 3,
        dhikrCompleted: 3,
      );

      final action = rule.evaluate(context);

      expect(action, isNotNull);
      expect(action!.destination, HomeSmartActionDestination.stats);
      expect(action.title, equals(mockL10n.homeSmartSilentSuccessTitle));
    });

    test('Pending prayer returns null', () {
      final context = createMockContext(
        prayers: [
          const HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.prayed,
            isJumuah: false,
          ),
          const HomePrayerItem(
            type: HomePrayerType.dhuhr,
            status: FardStatus.notMarked,
            isJumuah: false,
          ),
        ],
        amalTotal: 5,
        amalCompleted: 5,
        dhikrTotal: 3,
        dhikrCompleted: 3,
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Missed prayer returns null', () {
      final context = createMockContext(
        prayers: [
          const HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.missed,
            isJumuah: false,
          ),
        ],
        amalTotal: 5,
        amalCompleted: 5,
        dhikrTotal: 3,
        dhikrCompleted: 3,
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Pending amal returns null', () {
      final context = createMockContext(
        prayers: [
          const HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.prayed,
            isJumuah: false,
          ),
        ],
        amalTotal: 5,
        amalCompleted: 4, // 1 pending
        dhikrTotal: 3,
        dhikrCompleted: 3,
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Pending dhikr returns null', () {
      final context = createMockContext(
        prayers: [
          const HomePrayerItem(
            type: HomePrayerType.fajr,
            status: FardStatus.prayed,
            isJumuah: false,
          ),
        ],
        amalTotal: 5,
        amalCompleted: 5,
        dhikrTotal: 3,
        dhikrCompleted: 2, // 1 pending
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Loading state should not reach this rule (returns null)', () {
      final context = createMockContext(isLoading: true);

      final action = rule.evaluate(context);
      expect(action, isNull);
    });
  });
}
