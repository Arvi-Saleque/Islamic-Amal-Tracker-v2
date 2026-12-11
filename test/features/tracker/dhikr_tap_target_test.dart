import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/utils/dhikr_tap_target.dart';

/// The rule chosen on 2026-11-24 for a "+" made without picking a time.
void main() {
  RoutineTime time(RoutineSlot slot) => RoutineTime(
    key: RoutineTimeKey.builtin(slot),
    start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 0),
    end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 0),
    repeat: const PlanRepeat(),
    category: 'ibadah',
  );
  int at(int hour, [int minute = 0]) => hour * 60 + minute;

  final fajr = DhikrTapWindow(time(RoutineSlot.afterFajr), at(5), at(6, 30));
  final asr = DhikrTapWindow(time(RoutineSlot.afterAsr), at(15, 30), at(17));
  final maghrib = DhikrTapWindow(
    time(RoutineSlot.afterMaghrib),
    at(17, 20),
    at(18, 30),
  );

  DhikrTapTarget resolve(
    List<DhikrTapWindow> windows,
    Map<RoutineTimeKey, int> room,
    int now,
  ) => resolveDhikrTapTarget(
    windows: windows,
    roomIn: (key) => room[key] ?? 0,
    nowMinute: now,
  );

  test('no routine time: the whole day, as before', () {
    expect(resolve(const [], const {}, at(12)).isDay, isTrue);
  });

  group('case 1: 50 a day, only Asr', () {
    test('before Asr nothing is added', () {
      final target = resolve([asr], {asr.key: 50}, at(10));
      expect(target.blocked, DhikrTapBlock.notStarted);
      expect(target.next, asr);
    });

    test('during Asr it counts there until full', () {
      expect(resolve([asr], {asr.key: 50}, at(16)).slot, asr.key);
      final full = resolve([asr], {asr.key: 0}, at(16));
      expect(full.blocked, DhikrTapBlock.timeFull);
      expect(full.next, isNull);
    });

    test('after Asr a missed Asr is not counted any more (2026-12-07)', () {
      expect(
        resolve([asr], {asr.key: 20}, at(21)).blocked,
        DhikrTapBlock.timeOver,
      );
      expect(
        resolve([asr], {asr.key: 0}, at(21)).blocked,
        DhikrTapBlock.allDone,
      );
    });
  });

  group('case 2: 50 a day, Fajr and Maghrib (25 each)', () {
    final both = [fajr, maghrib];

    test('during Fajr it counts there; when full it stops', () {
      expect(
        resolve(both, {fajr.key: 25, maghrib.key: 25}, at(5, 30)).slot,
        fajr.key,
      );
      final full = resolve(both, {fajr.key: 0, maghrib.key: 25}, at(5, 30));
      expect(full.blocked, DhikrTapBlock.timeFull);
      expect(full.next, maghrib);
    });

    test('between them nothing counts: no late Fajr, no early Maghrib', () {
      final missed = resolve(both, {fajr.key: 10, maghrib.key: 25}, at(12));
      expect(missed.blocked, DhikrTapBlock.notStarted);
      expect(missed.next, maghrib);
      final done = resolve(both, {fajr.key: 0, maghrib.key: 25}, at(12));
      expect(done.blocked, DhikrTapBlock.notStarted);
      expect(done.next, maghrib);
    });

    test('a full Maghrib stops even with Fajr missed (rule "ka")', () {
      final target = resolve(both, {fajr.key: 15, maghrib.key: 0}, at(18));
      expect(target.blocked, DhikrTapBlock.timeFull);
    });

    test('at night every time is over: nothing is made up', () {
      expect(
        resolve(both, {fajr.key: 15, maghrib.key: 5}, at(22)).blocked,
        DhikrTapBlock.timeOver,
      );
      expect(
        resolve(both, {fajr.key: 15, maghrib.key: 0}, at(22)).blocked,
        DhikrTapBlock.timeOver,
      );
      expect(
        resolve(both, {fajr.key: 0, maghrib.key: 0}, at(22)).blocked,
        DhikrTapBlock.allDone,
      );
    });
  });

  group('last night after midnight (Tahajjud at 3 am)', () {
    // Last night's Tahajjud, carried past midnight: 2:50 to 4:50.
    final lastNight = DhikrTapWindow(
      time(RoutineSlot.tahajjud),
      at(2, 50),
      at(4, 50),
      lastNight: true,
    );
    // Tonight's Tahajjud (on today's plan, after midnight again).
    final tonight = DhikrTapWindow(
      time(RoutineSlot.tahajjud),
      at(26, 50),
      at(28, 50),
    );
    final windows = [lastNight, tonight, fajr];

    DhikrTapTarget resolveNight(int now, {int lastNightRoom = 7}) =>
        resolveDhikrTapTarget(
          windows: windows,
          roomIn: (key) => 7,
          lastNightRoomIn: (key) => lastNightRoom,
          nowMinute: now,
        );

    test('at 3 am it counts on last night\'s Tahajjud', () {
      final target = resolveNight(at(3));
      expect(target.slot, lastNight.key);
      expect(target.lastNight, isTrue);
    });

    test('last night\'s Tahajjud full: nothing, no spill', () {
      final target = resolveNight(at(3), lastNightRoom: 0);
      expect(target.blocked, DhikrTapBlock.timeFull);
      expect(target.next, fajr);
    });

    test('once it is over it is not made up', () {
      // 4:55: between Tahajjud and Fajr's time.
      final target = resolveNight(at(4, 55));
      expect(target.blocked, DhikrTapBlock.notStarted);
      expect(target.next, fajr);
    });

    test('during the day it counts today as before', () {
      final target = resolveNight(at(5, 30));
      expect(target.slot, fajr.key);
      expect(target.lastNight, isFalse);
    });
  });
  test('the counter takes the time running now, not the first one', () {
    // A user's screenshot, 2026-12-11 (Friday 1:42 PM): "Friday" (until
    // Dhuhr) came first under Dhuhr, so the counter said "সময় শেষ" while
    // After Dhuhr ran.
    final friday = time(RoutineSlot.friday);
    final afterDhuhr = time(RoutineSlot.afterDhuhr);
    final afterAsr = time(RoutineSlot.afterAsr);
    final gates = {
      friday: const DhikrTimeGate.over(canMarkDone: true),
      afterDhuhr: const DhikrTimeGate.open(),
      afterAsr: const DhikrTimeGate.notYet(930),
    };
    DhikrTimeGate gateOf(RoutineTime? t) => gates[t]!;
    expect(
      dhikrCounterTime([friday, afterDhuhr, afterAsr], gateOf),
      afterDhuhr,
    );
    expect(dhikrCounterTime([friday, afterAsr], gateOf), afterAsr);
    expect(dhikrCounterTime([friday], gateOf), friday);
  });
}
