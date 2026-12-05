import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_nudges.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_sticky.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';

const _ownId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

class _Texts implements RoutineStickyTexts {
  @override
  String title(String time, DateTime start, DateTime end) => '$time running';
  @override
  String left(List<String> items) => items.join(',');
  @override
  String empty() => 'empty';
}

final _today = DateTime(2026, 10, 29);
final _fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
final _asr = RoutineTimeKey.builtin(RoutineSlot.afterAsr);
final _own = RoutineTimeKey.custom(_ownId);

List<RoutineTime> _times() {
  final all = resolveRoutineTimes(const [
    PlanBlockRule(
      id: _ownId,
      remoteId: _ownId,
      title: 'Math',
      category: 'study',
      start: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 8 * 60),
      end: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 9 * 60),
      repeat: PlanRepeat(),
    ),
  ]);
  return visibleRoutineTimes(all, {_fajr, _asr});
}

RoutineNudgeInput _input({
  DateTime? now,
  Map<RoutineTimeKey, List<String>>? pendingToday,
  Set<RoutineTimeKey> marked = const {},
  Set<RoutineTimeKey> skipped = const {},
}) => RoutineNudgeInput(
  now: now ?? DateTime(2026, 10, 29, 4),
  times: _times(),
  names: {_fajr: 'Fajr', _asr: 'Asr', _own: 'Math'},
  itemTitles: {
    _fajr: ['Azkar', 'Tasbih'],
    _asr: ['Durood'],
  },
  pendingToday:
      pendingToday ??
      {
        _fajr: ['Tasbih'],
        _asr: ['Durood'],
      },
  markedToday: marked,
  skippedToday: skipped,
  withOwnReminder: const {},
  turnedOff: const {},
  prayersOf: (_) => PrayerMinutes.fallback,
  instantOf: (day, minute) =>
      DateTime(day.year, day.month, day.day).add(Duration(minutes: minute)),
);

void main() {
  test('nothing when no time is turned on', () {
    expect(
      planRoutineSticky(_input(), today: _today, on: const {}, texts: _Texts()),
      isEmpty,
    );
  });

  test('only the turned-on times, today and tomorrow, with what is left', () {
    final windows = planRoutineSticky(
      _input(),
      today: _today,
      on: {_fajr, _own},
      texts: _Texts(),
    );
    expect(windows.map((w) => w.id), [
      '2026-10-29|after_fajr',
      '2026-10-29|time:$_ownId',
      '2026-10-30|after_fajr',
      '2026-10-30|time:$_ownId',
    ]);
    expect(windows.first.title, 'Fajr running');
    expect(windows.first.body, 'Tasbih');
    expect(windows[1].body, 'empty');
    // Tomorrow lists every item.
    expect(windows[2].body, 'Azkar,Tasbih');
    for (final w in windows) {
      expect(w.end.isAfter(w.start), isTrue);
    }
  });

  test('a time done today, or an empty own time marked, is left out today', () {
    final windows = planRoutineSticky(
      _input(
        pendingToday: {
          _fajr: const [],
          _asr: ['Durood'],
        },
        marked: {_own},
      ),
      today: _today,
      on: {_fajr, _own},
      texts: _Texts(),
      days: 1,
    );
    expect(windows, isEmpty);
  });

  test('a time skipped today is left out today', () {
    final windows = planRoutineSticky(
      _input(skipped: {_own}),
      today: _today,
      on: {_own},
      texts: _Texts(),
      days: 1,
    );
    expect(windows, isEmpty);
  });

  test(
    "today's ended window stays (missed), tomorrow's ended one does not",
    () {
      final late = DateTime(2026, 10, 30, 23);
      final windows = planRoutineSticky(
        _input(now: late),
        today: _today,
        on: {_own},
        texts: _Texts(),
      );
      expect(windows.map((w) => w.id), ['2026-10-29|time:$_ownId']);
      final missed = missedRoutineWindows(
        planRoutineSticky(
          _input(now: DateTime(2026, 10, 29, 10)),
          today: _today,
          on: {_fajr, _own},
          texts: _Texts(),
        ),
        today: _today,
        now: DateTime(2026, 10, 29, 10),
      );
      expect(missed.map((w) => w.key), ['after_fajr', 'time:$_ownId']);
    },
  );

  test('a move puts the time somewhere else today only', () {
    final from = DateTime(2026, 10, 29, 20);
    final to = DateTime(2026, 10, 29, 21);
    final windows = planRoutineSticky(
      _input(),
      today: _today,
      on: {_own},
      texts: _Texts(),
      moves: {_own: (from, to)},
    );
    expect(windows.first.start, from);
    expect(windows.first.end, to);
    expect(windows[1].start, DateTime(2026, 10, 30, 8));
  });

  test('back to back from now keeps each length', () {
    final missed = planRoutineSticky(
      _input(),
      today: _today,
      on: {_own},
      texts: _Texts(),
      days: 1,
    );
    final now = DateTime(2026, 10, 29, 10, 7);
    final moves = planBackToBack([...missed, ...missed.map(_renamed)], now);
    expect(moves['time:$_ownId'], (now, now.add(const Duration(hours: 1))));
    expect(moves['x']!.$1, now.add(const Duration(hours: 1)));
  });

  test('free slots: first gap that fits, from the next 5 minutes', () {
    final missed = planRoutineSticky(
      _input(),
      today: _today,
      on: {_own},
      texts: _Texts(),
      days: 1,
    );
    final now = DateTime(2026, 10, 29, 10, 7);
    final moves = planFreeSlots(
      [...missed, _renamed(missed.first)],
      busy: [(DateTime(2026, 10, 29, 10, 30), DateTime(2026, 10, 29, 12))],
      now: now,
      dayEnd: DateTime(2026, 10, 29, 13, 30),
    );
    // 10:10-10:30 is too short for an hour: after 12:00.
    expect(moves['time:$_ownId'], (
      DateTime(2026, 10, 29, 12),
      DateTime(2026, 10, 29, 13),
    ));
    // The second does not fit before the day ends.
    expect(moves.containsKey('x'), isFalse);
  });

  test('the json the phone reads', () {
    final windows = planRoutineSticky(
      _input(),
      today: _today,
      on: {_fajr},
      texts: _Texts(),
      days: 1,
    );
    final json = encodeRoutineStickyWindows(windows);
    expect(json, contains('"key":"after_fajr"'));
    expect(json, contains('"start":'));
  });

  test('done events go to the phone', () {
    final windows = planRoutineSticky(
      _input(),
      today: _today,
      on: {_own},
      texts: _Texts(),
      days: 1,
      done: (key, today) => [RoutineDoneEvent.ownTime(key.value)],
    );
    final json = encodeRoutineStickyWindows(windows);
    expect(json, contains('"type":"mark_routine_time_done"'));
    expect(json, contains('"q":"amal"'));
  });
}

RoutineStickyWindow _renamed(RoutineStickyWindow w) => RoutineStickyWindow(
  id: '${w.day}|x',
  key: 'x',
  name: w.name,
  title: w.title,
  body: w.body,
  start: w.start,
  end: w.end,
);
