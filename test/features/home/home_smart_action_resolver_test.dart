import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/utils/home_smart_action_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';

void main() {
  group('HomeSmartActionResolver', () {
    test('active current prayer has highest priority', () {
      final result = _resolve(
        prayer: const HomePrayerSummary(
          completed: 0,
          total: 2,
          prayers: [
            HomePrayerItem(
              type: HomePrayerType.fajr,
              status: FardStatus.missed,
              isJumuah: false,
            ),
            HomePrayerItem(
              type: HomePrayerType.asr,
              status: FardStatus.notMarked,
              isJumuah: false,
            ),
          ],
        ),
        prayerHero: _hero(currentWindowType: PrayerWindowType.asr),
        dhikr: _activeDhikr,
      );

      expect(result.kind, HomeSmartActionKind.activePrayer);
      expect(result.prayerItem?.type, HomePrayerType.asr);
      expect(result.destination, HomeSmartActionDestination.prayer);
    });

    test(
      'missed previous prayer produces kaza action without active prayer',
      () {
        final result = _resolve(
          prayer: const HomePrayerSummary(
            completed: 0,
            total: 1,
            prayers: [
              HomePrayerItem(
                type: HomePrayerType.fajr,
                status: FardStatus.missed,
                isJumuah: false,
              ),
            ],
          ),
          prayerHero: _hero(
            nextWindowType: PrayerWindowType.asr,
            nextPrayerTime: _nearPrayerTime,
          ),
        );

        expect(result.kind, HomeSmartActionKind.missedPrayer);
        expect(result.prayerItem?.type, HomePrayerType.fajr);
        expect(result.destination, HomeSmartActionDestination.kaza);
      },
    );

    test('upcoming prayer inside threshold produces upcoming action', () {
      final result = _resolve(
        prayer: _pendingAsrPrayer,
        prayerHero: _hero(
          nextWindowType: PrayerWindowType.asr,
          nextPrayerTime: _nearPrayerTime,
        ),
        amal: _unfinishedAmal,
        dhikr: _activeDhikr,
      );

      expect(result.kind, HomeSmartActionKind.upcomingPrayer);
      expect(result.prayerWindowType, PrayerWindowType.asr);
      expect(result.prayerTime, _nearPrayerTime);
    });

    test('in-progress dhikr produces continue action', () {
      final result = _resolve(dhikr: _activeDhikr);

      expect(result.kind, HomeSmartActionKind.continueDhikr);
      expect(result.dhikrItem?.name, 'SubhanAllah');
      expect(result.destination, HomeSmartActionDestination.dhikr);
    });

    test('unfinished amal is preferred over unstarted dhikr', () {
      final result = _resolve(amal: _unfinishedAmal, dhikr: _unstartedDhikr);

      expect(result.kind, HomeSmartActionKind.amal);
      expect(result.amalItem?.name, 'Use miswak');
      expect(result.destination, HomeSmartActionDestination.amal);
    });

    test('unfinished dhikr produces dhikr action', () {
      final result = _resolve(dhikr: _unstartedDhikr);

      expect(result.kind, HomeSmartActionKind.dhikr);
      expect(result.dhikrItem?.name, 'SubhanAllah');
      expect(result.destination, HomeSmartActionDestination.dhikr);
    });

    test('all-complete action requires every summary to be complete', () {
      final done = _resolve();
      final unresolved = _resolve(prayer: _pendingAsrPrayer);

      expect(done.kind, HomeSmartActionKind.done);
      expect(done.destination, HomeSmartActionDestination.stats);
      expect(unresolved.kind, HomeSmartActionKind.review);
      expect(unresolved.destination, HomeSmartActionDestination.prayer);
    });

    test('missing summary data returns unavailable without crashing', () {
      expect(
        () => HomeSmartActionResolver.resolve(
          prayer: null,
          prayerHero: null,
          amal: null,
          dhikr: null,
          now: _now,
        ),
        returnsNormally,
      );

      final result = HomeSmartActionResolver.resolve(
        prayer: null,
        prayerHero: _hero(),
        amal: null,
        dhikr: null,
        now: _now,
      );

      expect(result.kind, HomeSmartActionKind.unavailable);
    });

    test('active window is never repeated as an upcoming prayer', () {
      final result = _resolve(
        prayer: const HomePrayerSummary(
          completed: 1,
          total: 1,
          prayers: [
            HomePrayerItem(
              type: HomePrayerType.asr,
              status: FardStatus.prayed,
              isJumuah: false,
            ),
          ],
        ),
        prayerHero: _hero(
          currentWindowType: PrayerWindowType.asr,
          nextWindowType: PrayerWindowType.asr,
          nextPrayerTime: _nearPrayerTime,
        ),
      );

      expect(result.kind, HomeSmartActionKind.done);
    });

    test('completed kaza is resolved rather than offered again', () {
      final result = _resolve(
        prayer: const HomePrayerSummary(
          completed: 0,
          total: 1,
          prayers: [
            HomePrayerItem(
              type: HomePrayerType.fajr,
              status: FardStatus.kaza,
              isJumuah: false,
            ),
          ],
        ),
      );

      expect(result.kind, HomeSmartActionKind.done);
      expect(result.destination, HomeSmartActionDestination.stats);
    });
  });
}

HomeSmartActionResolution _resolve({
  HomePrayerSummary? prayer = _emptyPrayer,
  HomePrayerHeroState? prayerHero = _readyHero,
  HomeAmalSummary? amal = _emptyAmal,
  HomeDhikrSummary? dhikr = _emptyDhikr,
}) {
  return HomeSmartActionResolver.resolve(
    prayer: prayer,
    prayerHero: prayerHero,
    amal: amal,
    dhikr: dhikr,
    now: _now,
  );
}

HomePrayerHeroState _hero({
  PrayerWindowType? currentWindowType,
  PrayerWindowType? nextWindowType,
  DateTime? nextPrayerTime,
}) {
  return HomePrayerHeroState(
    status: HomePrayerHeroStatus.ready,
    summary: _emptyPrayer,
    currentWindowType: currentWindowType,
    nextWindowType: nextWindowType,
    nextPrayerTime: nextPrayerTime,
  );
}

final _now = DateTime(2026, 5, 16, 14);
final _nearPrayerTime = DateTime(2026, 5, 16, 14, 38);

const _readyHero = HomePrayerHeroState(
  status: HomePrayerHeroStatus.ready,
  summary: _emptyPrayer,
);

const _emptyPrayer = HomePrayerSummary(completed: 0, total: 0, prayers: []);

const _pendingAsrPrayer = HomePrayerSummary(
  completed: 0,
  total: 1,
  prayers: [
    HomePrayerItem(
      type: HomePrayerType.asr,
      status: FardStatus.notMarked,
      isJumuah: false,
    ),
  ],
);

const _emptyAmal = HomeAmalSummary(
  completed: 0,
  partial: 0,
  total: 0,
  topItems: [],
  extraPendingCount: 0,
);

const _unfinishedAmal = HomeAmalSummary(
  completed: 0,
  partial: 0,
  total: 1,
  topItems: [HomeAmalItem(name: 'Use miswak', isDone: false)],
  extraPendingCount: 0,
);

const _emptyDhikr = HomeDhikrSummary(
  completedCount: 0,
  totalCount: 0,
  completedItems: 0,
  totalItems: 0,
  topActiveItems: [],
);

const _activeDhikr = HomeDhikrSummary(
  completedCount: 1,
  totalCount: 33,
  completedItems: 0,
  totalItems: 1,
  topActiveItems: [
    HomeDhikrItem(
      name: 'SubhanAllah',
      completedCount: 1,
      targetCount: 33,
      isCompleted: false,
    ),
  ],
);

const _unstartedDhikr = HomeDhikrSummary(
  completedCount: 0,
  totalCount: 33,
  completedItems: 0,
  totalItems: 1,
  topActiveItems: [
    HomeDhikrItem(
      name: 'SubhanAllah',
      completedCount: 0,
      targetCount: 33,
      isCompleted: false,
    ),
  ],
);
