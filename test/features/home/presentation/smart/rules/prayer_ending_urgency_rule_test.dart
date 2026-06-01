import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/rules/prayer_ending_urgency_rule.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';

void main() {
  group('PrayerEndingUrgencyRule Tests', () {
    const rule = PrayerEndingUrgencyRule();
    final mockNow = DateTime(2026, 5, 30, 15, 0); // 3:00 PM
    final mockL10n = lookupAppLocalizations(const Locale('en'));

    HomeSmartContext createMockContext({
      HomePrayerHeroStatus status = HomePrayerHeroStatus.ready,
      PrayerWindowType? currentWindowType = PrayerWindowType.asr,
      DateTime? currentWindowEnd,
      FardStatus prayerStatus = FardStatus.notMarked,
    }) {
      return HomeSmartContext(
        prayer: HomePrayerSummary(
          completed: 0,
          total: 1,
          prayers: [
            HomePrayerItem(
              type: HomePrayerType.asr,
              status: prayerStatus,
              isJumuah: false,
            ),
          ],
        ),
        prayerHero: HomePrayerHeroState(
          status: status,
          summary: const HomePrayerSummary(completed: 0, total: 1, prayers: []),
          currentWindowType: currentWindowType,
          currentWindowEnd: currentWindowEnd,
        ),
        amal: null,
        dhikr: null,
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        now: mockNow,
        l10n: mockL10n,
      );
    }

    test(
      'Returns action when prayer is active, incomplete, and ending soon',
      () {
        final context = createMockContext(
          currentWindowEnd: mockNow.add(
            const Duration(minutes: 15),
          ), // Less than 20 mins
        );

        final action = rule.evaluate(context);

        expect(action, isNotNull);
        expect(action!.destination, HomeSmartActionDestination.prayer);
        expect(action.title, contains('time is almost ending'));
      },
    );

    test('Returns null when prayer is already completed', () {
      final context = createMockContext(
        currentWindowEnd: mockNow.add(const Duration(minutes: 15)),
        prayerStatus: FardStatus.prayed,
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Returns null when prayer time is not close to ending', () {
      final context = createMockContext(
        currentWindowEnd: mockNow.add(
          const Duration(minutes: 30),
        ), // Greater than 20 mins
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });

    test('Returns null when prayer times are unavailable', () {
      final context = createMockContext(
        status: HomePrayerHeroStatus.notConfigured,
        currentWindowEnd: mockNow.add(const Duration(minutes: 15)),
      );

      final action = rule.evaluate(context);
      expect(action, isNull);
    });
  });
}
