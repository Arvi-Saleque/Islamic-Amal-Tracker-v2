import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';

void main() {
  group('HomeSmartContext helper getters', () {
    final mockDate = DateTime(2026, 5, 30, 10, 0);

    test('isPrayerWindowEndingSoon returns true when < 20m', () {
      final ctx = HomeSmartContext(
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        prayer: null,
        prayerHero: HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: const HomePrayerSummary(completed: 0, total: 0, prayers: []),
          currentWindowEnd: mockDate.add(const Duration(minutes: 15)),
        ),
        amal: null,
        dhikr: null,
        now: mockDate,
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      expect(ctx.isPrayerWindowEndingSoon, isTrue);
    });

    test('isPrayerWindowEndingSoon returns false when > 20m', () {
      final ctx = HomeSmartContext(
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        prayer: null,
        prayerHero: HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: const HomePrayerSummary(completed: 0, total: 0, prayers: []),
          currentWindowEnd: mockDate.add(const Duration(minutes: 30)),
        ),
        amal: null,
        dhikr: null,
        now: mockDate,
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      expect(ctx.isPrayerWindowEndingSoon, isFalse);
    });

    test('isFajrWindowActive returns true for Fajr', () {
      final ctx = HomeSmartContext(
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        prayer: null,
        prayerHero: const HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: HomePrayerSummary(completed: 0, total: 0, prayers: []),
          currentWindowType: PrayerWindowType.fajr,
        ),
        amal: null,
        dhikr: null,
        now: mockDate,
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      expect(ctx.isFajrWindowActive, isTrue);
      expect(ctx.isDayEnding, isFalse);
    });

    test('isDayEnding returns true for Isha', () {
      final ctx = HomeSmartContext(
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        prayer: null,
        prayerHero: const HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          summary: HomePrayerSummary(completed: 0, total: 0, prayers: []),
          currentWindowType: PrayerWindowType.isha,
        ),
        amal: null,
        dhikr: null,
        now: mockDate,
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      expect(ctx.isDayEnding, isTrue);
      expect(ctx.isFajrWindowActive, isFalse);
    });

    test('allCoreTasksComplete calculates based on all summaries', () {
      final ctx = HomeSmartContext(
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        prayer: const HomePrayerSummary(completed: 5, total: 5, prayers: []),
        prayerHero: null,
        amal: const HomeAmalSummary(
          completed: 2,
          partial: 0,
          total: 2,
          allPendingItems: [],
          topItems: [],
          extraPendingCount: 0,
        ),
        dhikr: const HomeDhikrSummary(
          completedCount: 33,
          totalCount: 33,
          completedItems: 1,
          totalItems: 1,
          allPendingItems: [],
          topActiveItems: [],
        ),
        now: mockDate,
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      expect(ctx.allCoreTasksComplete, isTrue);
    });
  });

  group('HomeSmartContext routine matching logic', () {
    final mockDate = DateTime(2026, 5, 30, 21, 0);

    test(
      'HomeSmartContext detects pending afterIsha routine using metadata',
      () {
        final ctx = HomeSmartContext(
          pendingAmalCandidates: [
            const HomeAmalItem(
              id: '1',
              trackerType: TrackerType.boolean,
              name: 'NonEnglishName', // No English keywords
              routineSlot: RoutineSlot.afterIsha,
              isDone: false,
            ),
          ],
          pendingDhikrCandidates: const [],
          prayer: null,
          prayerHero: const HomePrayerHeroState(
            status: HomePrayerHeroStatus.ready,
            summary: HomePrayerSummary(completed: 0, total: 0, prayers: []),
            currentWindowType: PrayerWindowType.isha,
          ),
          amal: null,
          dhikr: null,
          now: mockDate,
          l10n: lookupAppLocalizations(const Locale('en')),
        );

        expect(ctx.hasPendingAfterIshaRoutine, isTrue);
        expect(ctx.hasPendingBeforeSleepRoutine, isFalse);
      },
    );

    test(
      'HomeSmartContext detects pending beforeSleep routine using metadata',
      () {
        final ctx = HomeSmartContext(
          pendingAmalCandidates: [
            const HomeAmalItem(
              id: '2',
              trackerType: TrackerType.boolean,
              name: 'NonEnglishName', // No English keywords
              routineSlot: RoutineSlot.beforeSleep,
              isDone: false,
            ),
          ],
          pendingDhikrCandidates: const [],
          prayer: null,
          prayerHero: const HomePrayerHeroState(
            status: HomePrayerHeroStatus.ready,
            summary: HomePrayerSummary(completed: 0, total: 0, prayers: []),
            currentWindowType: PrayerWindowType.isha,
          ),
          amal: null,
          dhikr: null,
          now: mockDate,
          l10n: lookupAppLocalizations(const Locale('en')),
        );

        expect(ctx.hasPendingBeforeSleepRoutine, isTrue);
        expect(ctx.hasPendingAfterIshaRoutine, isFalse);
      },
    );

    test(
      'afterIsha does not incorrectly return false when keyword matches',
      () {
        final ctx = HomeSmartContext(
          pendingAmalCandidates: [
            const HomeAmalItem(
              id: '3',
              trackerType: TrackerType.boolean,
              name: 'Read after Isha', // English keyword match
              routineSlot: null,
              isDone: false,
            ),
          ],
          pendingDhikrCandidates: const [],
          prayer: null,
          prayerHero: const HomePrayerHeroState(
            status: HomePrayerHeroStatus.ready,
            summary: HomePrayerSummary(completed: 0, total: 0, prayers: []),
            currentWindowType: PrayerWindowType.isha,
          ),
          amal: null,
          dhikr: null,
          now: mockDate,
          l10n: lookupAppLocalizations(const Locale('en')),
        );

        expect(ctx.hasPendingAfterIshaRoutine, isTrue);
        expect(ctx.hasPendingBeforeSleepRoutine, isFalse);
      },
    );
  });
}
