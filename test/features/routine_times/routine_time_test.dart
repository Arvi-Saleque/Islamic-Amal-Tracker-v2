import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/models/amal_time_group.dart';

const _customId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

// Fajr 05:00, sunrise 06:15, Dhuhr 13:00, Asr 16:30, Maghrib 18:00,
// Isha 19:30.
const _prayers = PrayerMinutes.fallback;

final _thursday = DateTime(2026, 10, 29);
final _friday = DateTime(2026, 10, 30);

PlanBlockRule _custom({
  String title = 'Math',
  PlanTimePoint start = const PlanTimePoint(
    anchor: PlanAnchor.fixed,
    minutes: 8 * 60,
  ),
  PlanTimePoint end = const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 0),
}) => PlanBlockRule(
  id: _customId,
  remoteId: _customId,
  title: title,
  category: 'study',
  start: start,
  end: end,
  repeat: const PlanRepeat(),
);

PlanBlockRule _change(
  RoutineSlot slot, {
  required PlanTimePoint start,
  required PlanTimePoint end,
}) => PlanBlockRule(
  id: 'row-${slot.value}',
  remoteId: 'row-${slot.value}',
  title: slot.value,
  category: 'ibadah',
  start: start,
  end: end,
  repeat: const PlanRepeat(),
  builtinKey: slot.value,
);

int _minute(PlanTimePoint point) => point.anchor == PlanAnchor.fixed
    ? point.minutes
    : _prayers.of(point.anchor) + point.minutes;

void main() {
  test('with no rows: the built-in times at their defaults', () {
    final times = resolveRoutineTimes(const []);
    expect(times.map((t) => t.builtin), RoutineSlot.values);
    expect(times.every((t) => t.isBuiltin && !t.pinned), isTrue);
    expect(times.every((t) => t.blockId == null), isTrue);
    expect(times.map((t) => t.key.value), [
      for (final slot in RoutineSlot.values) slot.value,
    ]);

    final fajr = times[1];
    expect(fajr.builtin, RoutineSlot.afterFajr);
    expect(_minute(fajr.start), 5 * 60 + 20);
    expect(_minute(fajr.end), 6 * 60 + 15);

    final friday = times.last;
    expect(friday.repeat.occursOn(_friday), isTrue);
    expect(friday.repeat.occursOn(_thursday), isFalse);
  });

  test('no default window runs into a prayer', () {
    for (final time in resolveRoutineTimes(const [])) {
      for (final day in [_thursday, _friday]) {
        if (!time.repeat.occursOn(day)) continue;
        final (start, end) = time.windowOn(day);
        final span = resolvePlanBlockSpan(
          start: start,
          end: end,
          today: _prayers,
          tomorrow: _prayers,
        );
        final spots = prayerSpotsFor(
          _prayers,
          isFriday: day.weekday == DateTime.friday,
        );
        expect(
          prayersOverlapping(span, spots),
          isEmpty,
          reason: '${time.key} on $day',
        );
      }
    }
  });

  test("a user's change replaces the default; own times come last", () {
    final times = resolveRoutineTimes([
      _custom(),
      _change(
        RoutineSlot.afterFajr,
        start: const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: 30),
        end: const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: 90),
      ),
    ]);
    expect(times, hasLength(10));
    final fajr = times.firstWhere((t) => t.builtin == RoutineSlot.afterFajr);
    expect(fajr.pinned, isTrue);
    expect(fajr.blockId, 'row-after_fajr');
    expect(fajr.start.minutes, 30);
    expect(fajr.title, isNull, reason: 'built-in names come from l10n');

    final own = times.last;
    expect(own.isCustom, isTrue);
    expect(own.pinned, isTrue);
    expect(own.key, RoutineTimeKey.custom(_customId));
    expect(own.key.value, 'time:$_customId');
    expect(own.title, 'Math');
    expect(own.blockId, _customId);
  });

  test('the routine page lists own, added and used built-in times', () {
    final times = resolveRoutineTimes([
      _custom(),
      _change(
        RoutineSlot.beforeSleep,
        start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 1320),
        end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 1350),
      ),
    ]);
    final shown = visibleRoutineTimes(times, {
      RoutineTimeKey.builtin(RoutineSlot.afterAsr),
      RoutineTimeKey.custom('gone'),
    });
    expect(shown.map((t) => t.key.value), [
      'after_asr',
      'before_sleep',
      'time:$_customId',
    ]);

    expect(
      unknownRoutineTimeKeys(times, [
        RoutineTimeKey.builtin(RoutineSlot.afterAsr),
        RoutineTimeKey.custom('gone'),
        RoutineTimeKey.custom(_customId),
      ]),
      {RoutineTimeKey.custom('gone')},
    );
  });

  group('After Dhuhr on a Friday', () {
    test('moves past Jumuah, keeping its length', () {
      final dhuhr = resolveRoutineTimes(
        const [],
      ).firstWhere((t) => t.builtin == RoutineSlot.afterDhuhr);
      final (thuStart, thuEnd) = dhuhr.windowOn(_thursday);
      expect((thuStart.minutes, thuEnd.minutes), (20, 60));
      final (friStart, friEnd) = dhuhr.windowOn(_friday);
      expect((friStart.minutes, friEnd.minutes), (60, 100));

      final rules = dhuhr.toPlanRules();
      expect(rules.map((r) => r.id), [
        'builtin:after_dhuhr',
        'builtin:after_dhuhr@friday',
      ]);
      expect(rules.first.repeat.occursOn(_friday), isFalse);
      expect(rules.last.repeat.occursOn(_friday), isTrue);
      expect(rules.last.start.minutes, 60);
      expect(rules.every((r) => r.builtinKey == 'after_dhuhr'), isTrue);
    });

    test('a window the user moved past Jumuah stays as it is', () {
      final dhuhr = resolveRoutineTimes([
        _change(
          RoutineSlot.afterDhuhr,
          start: const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 70),
          end: const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 120),
        ),
      ]).firstWhere((t) => t.builtin == RoutineSlot.afterDhuhr);
      expect(dhuhr.windowOn(_friday).$1.minutes, 70);
      expect(dhuhr.toPlanRules(), hasLength(1));
      expect(dhuhr.toPlanRules().single.id, 'builtin:after_dhuhr');
    });
  });

  test('timeline rules: built-in ids never use the row id', () {
    final times = resolveRoutineTimes([
      _custom(),
      _change(
        RoutineSlot.afterAsr,
        start: const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 30),
        end: const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 60),
      ),
    ]);
    final asr = times.firstWhere((t) => t.builtin == RoutineSlot.afterAsr);
    expect(asr.toPlanRules().single.id, 'builtin:after_asr');
    expect(times.last.toPlanRules().single.id, _customId);
    expect(times.last.toPlanRules().single.builtinKey, isNull);
  });

  test('sun path group: built-in by prayer, own time by its start', () {
    final times = resolveRoutineTimes([_custom()]);
    expect(
      times
          .firstWhere((t) => t.builtin == RoutineSlot.tahajjud)
          .groupOn(_prayers),
      AmalTimeGroup.fajr,
    );
    expect(
      times
          .firstWhere((t) => t.builtin == RoutineSlot.beforeSleep)
          .groupOn(_prayers),
      AmalTimeGroup.isha,
    );
    expect(times.last.groupOn(_prayers), AmalTimeGroup.fajr, reason: '08:00');
    expect(
      resolveRoutineTimes([
        _custom(
          start: const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 30),
          end: const PlanTimePoint(anchor: PlanAnchor.maghrib, minutes: -5),
        ),
      ]).last.groupOn(_prayers),
      AmalTimeGroup.asr,
    );
  });

  test('the time running now', () {
    final times = resolveRoutineTimes([_custom()]);
    RoutineTime? at(int minute, DateTime day) => routineTimeAt(
      times,
      day: day,
      minute: minute,
      yesterday: _prayers,
      today: _prayers,
      tomorrow: _prayers,
    );
    expect(at(5 * 60 + 30, _thursday)?.builtin, RoutineSlot.afterFajr);
    expect(at(9 * 60, _thursday)?.key, RoutineTimeKey.custom(_customId));
    expect(at(13 * 60 + 70, _friday)?.builtin, RoutineSlot.afterDhuhr);
    expect(at(13 * 60 + 30, _friday)?.builtin, isNot(RoutineSlot.afterDhuhr));
    expect(at(60, _thursday), isNull, reason: 'before the last third');
    expect(at(3 * 60, _thursday)?.builtin, RoutineSlot.tahajjud);
  });

  test('the editor gets one rule with the time\'s own window and days', () {
    final times = resolveRoutineTimes([
      _custom(),
      _change(
        RoutineSlot.afterDhuhr,
        start: const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 30),
        end: const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 50),
      ),
    ]);
    final dhuhr = times.firstWhere((t) => t.builtin == RoutineSlot.afterDhuhr);
    final rule = dhuhr.toEditableRule();
    expect(rule.id, 'builtin:after_dhuhr');
    expect(rule.builtinKey, 'after_dhuhr');
    expect(rule.start.minutes, 30, reason: 'not moved for Friday');
    expect(rule.repeat.occursOn(_friday), isTrue);
    expect(dhuhr.isChanged, isTrue);

    final own = times.last.toEditableRule();
    expect(own.id, _customId);
    expect(own.remoteId, _customId);
    expect(own.title, 'Math');
    expect(times.last.toPlanRules().single.remoteId, _customId);
    expect(times.last.isChanged, isFalse);
  });

  test('a built-in time at its default is not "changed"', () {
    final base = builtinRoutineTimeDefaults[RoutineSlot.friday]!;
    final pinnedAtDefault = resolveRoutineTimes([
      PlanBlockRule(
        id: 'row-friday',
        title: 'Friday',
        category: 'ibadah',
        start: base.start,
        end: base.end,
        repeat: base.repeat,
        builtinKey: 'friday',
      ),
    ]).firstWhere((t) => t.builtin == RoutineSlot.friday);
    expect(pinnedAtDefault.pinned, isTrue);
    expect(pinnedAtDefault.isChanged, isFalse);
    expect(resolveRoutineTimes(const []).any((t) => t.isChanged), isFalse);
  });

  test('an item counts under its first time that exists', () {
    final times = resolveRoutineTimes([
      _custom(
        start: const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 30),
        end: const PlanTimePoint(anchor: PlanAnchor.maghrib, minutes: -10),
      ),
    ]);
    expect(
      firstRoutineTimeOf('time:gone,after_isha', times)?.builtin,
      RoutineSlot.afterIsha,
    );
    expect(
      firstRoutineTimeOf('time:$_customId,after_fajr', times)?.key.value,
      'time:$_customId',
    );
    expect(firstRoutineTimeOf('time:gone', times), isNull);
    expect(firstRoutineTimeOf(null, times), isNull);

    expect(
      amalGroupOfItem('time:$_customId', times, _prayers),
      AmalTimeGroup.asr,
    );
    expect(
      amalGroupOfItem('tahajjud,after_asr', times, _prayers),
      AmalTimeGroup.fajr,
    );
    expect(amalGroupOfItem('', times, _prayers), AmalTimeGroup.anytime);
  });

  test('"Before sleep" takes the half hour before the own sleep time', () {
    PlanBlockRule sleep(PlanTimePoint start) => PlanBlockRule(
      id: 'sleep',
      title: 'Sleep',
      category: 'sleep',
      start: start,
      end: const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -10),
      repeat: const PlanRepeat(),
    );
    RoutineTime beforeSleep(List<PlanBlockRule> rules) => resolveRoutineTimes(
      rules,
    ).firstWhere((t) => t.builtin == RoutineSlot.beforeSleep);

    final at23 = beforeSleep([
      sleep(const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 23 * 60)),
    ]);
    expect(at23.start.minutes, 22 * 60 + 30);
    expect(at23.end.minutes, 23 * 60);
    expect(at23.isChanged, isFalse, reason: 'it is the default now');
    expect(at23.pinned, isFalse);

    final atMidnight = beforeSleep([
      sleep(const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 10)),
    ]);
    expect(atMidnight.start.minutes, 1440 - 20);

    final afterIsha = beforeSleep([
      sleep(const PlanTimePoint(anchor: PlanAnchor.isha, minutes: 90)),
    ]);
    expect(
      afterIsha.start,
      const PlanTimePoint(anchor: PlanAnchor.isha, minutes: 60),
    );

    final userChanged = beforeSleep([
      sleep(const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 23 * 60)),
      _change(
        RoutineSlot.beforeSleep,
        start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 21 * 60),
        end: const PlanTimePoint(
          anchor: PlanAnchor.fixed,
          minutes: 21 * 60 + 20,
        ),
      ),
    ]);
    expect(userChanged.start.minutes, 21 * 60, reason: 'the user wins');
  });
}
