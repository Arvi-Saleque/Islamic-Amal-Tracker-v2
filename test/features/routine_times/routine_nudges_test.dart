import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/routine_nudge_notifications.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_nudges.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';

const _ownId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

class _Texts implements RoutineNudgeTexts {
  @override
  String startTitle(String time, int minutes) => 'start $time $minutes';
  @override
  String endTitle(String time, int minutes) => 'end $time $minutes';
  @override
  String itemsBody(List<String> items) => items.join(',');
  @override
  String emptyStartBody(String time) => 'empty $time';
}

// Fajr 05:00, sunrise 06:15, Dhuhr 13:00, Asr 16:30, Maghrib 18:00,
// Isha 19:30 every day.
final _today = DateTime(2026, 10, 29); // a Thursday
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
  Set<RoutineTimeKey> own = const {},
  Set<RoutineTimeKey> off = const {},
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
  withOwnReminder: own,
  turnedOff: off,
  prayersOf: (_) => PrayerMinutes.fallback,
  instantOf: (day, minute) =>
      DateTime(day.year, day.month, day.day).add(Duration(minutes: minute)),
);

List<String> _describe(List<RoutineNudge> nudges) => [
  for (final n in nudges)
    '${n.day} ${n.key} ${n.kind} '
        '${n.at.hour.toString().padLeft(2, '0')}:'
        '${n.at.minute.toString().padLeft(2, '0')} ${n.body}',
];

void main() {
  test('today: before start and before end, with what is left', () {
    final nudges = planRoutineNudges(
      _input(),
      today: _today,
      texts: _Texts(),
      days: 1,
    );
    expect(_describe(nudges), [
      '2026-10-29 after_fajr start 05:10 Tasbih',
      '2026-10-29 after_fajr end 06:05 Tasbih',
      '2026-10-29 time:$_ownId start 07:50 empty Math',
      '2026-10-29 after_asr start 16:40 Durood',
      '2026-10-29 after_asr end 17:40 Durood',
    ]);
    expect(nudges.first.title, 'start Fajr 10');
  });

  test('a later day lists every item', () {
    final nudges = planRoutineNudges(
      _input(),
      today: _today,
      texts: _Texts(),
      days: 2,
    );
    expect(
      _describe(nudges).where((n) => n.startsWith('2026-10-30 after_fajr')),
      [
        '2026-10-30 after_fajr start 05:10 Azkar,Tasbih',
        '2026-10-30 after_fajr end 06:05 Azkar,Tasbih',
      ],
    );
  });

  test('nothing for done, skipped, marked, own-reminder, off or past', () {
    final nudges = planRoutineNudges(
      _input(
        now: DateTime(2026, 10, 29, 5, 30),
        pendingToday: {
          _fajr: [],
          _asr: ['Durood'],
        },
        marked: {_own},
        skipped: {_asr},
      ),
      today: _today,
      texts: _Texts(),
      days: 1,
    );
    expect(nudges, isEmpty);

    final quiet = planRoutineNudges(
      _input(own: {_fajr}, off: {_asr, _own}),
      today: _today,
      texts: _Texts(),
      days: 1,
    );
    expect(quiet, isEmpty);
  });

  test('payloads round-trip and ids differ by day, time and kind', () {
    const labels = RoutineNudgeLabels(
      snooze: 'Later',
      skip: 'Skip',
      channelName: 'Gentle',
      channelDescription: '',
    );
    final nudge = RoutineNudge(
      day: '2026-10-29',
      key: 'after_fajr',
      kind: 'start',
      at: DateTime(2026, 10, 29, 5, 10),
      title: 'T',
      body: 'B',
    );
    final decoded = decodeRoutineNudgePayload(
      encodeRoutineNudgePayload(nudge, labels),
    )!;
    expect(decoded.nudge.key, 'after_fajr');
    expect(decoded.nudge.kind, 'start');
    expect(decoded.nudge.body, 'B');
    expect(decoded.labels.skip, 'Skip');
    expect(decodeRoutineNudgePayload('reminder:abc'), isNull);

    final ids = {
      routineNudgeNotificationId('2026-10-29', 'after_fajr', 'start'),
      routineNudgeNotificationId('2026-10-29', 'after_fajr', 'end'),
      routineNudgeNotificationId('2026-10-30', 'after_fajr', 'start'),
      routineNudgeNotificationId('2026-10-29', 'after_asr', 'start'),
    };
    expect(ids, hasLength(4));
    expect(ids.every((id) => id >= 0x50000000 && id < 0x60000000), isTrue);
  });
}
