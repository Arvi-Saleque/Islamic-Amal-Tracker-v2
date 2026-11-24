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

    test('after Asr a missed Asr is made up', () {
      expect(resolve([asr], {asr.key: 20}, at(21)).slot, asr.key);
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

    test('between them a missed Fajr is made up, never Maghrib early', () {
      expect(
        resolve(both, {fajr.key: 10, maghrib.key: 25}, at(12)).slot,
        fajr.key,
      );
      final done = resolve(both, {fajr.key: 0, maghrib.key: 25}, at(12));
      expect(done.blocked, DhikrTapBlock.notStarted);
      expect(done.next, maghrib);
    });

    test('a full Maghrib stops even with Fajr missed (rule "ka")', () {
      final target = resolve(both, {fajr.key: 15, maghrib.key: 0}, at(18));
      expect(target.blocked, DhikrTapBlock.timeFull);
    });

    test('at night the latest time with room comes first', () {
      expect(
        resolve(both, {fajr.key: 15, maghrib.key: 5}, at(22)).slot,
        maghrib.key,
      );
      expect(
        resolve(both, {fajr.key: 15, maghrib.key: 0}, at(22)).slot,
        fajr.key,
      );
      expect(
        resolve(both, {fajr.key: 0, maghrib.key: 0}, at(22)).blocked,
        DhikrTapBlock.allDone,
      );
    });
  });
}
