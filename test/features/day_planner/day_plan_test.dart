import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';

const _prayers = PrayerMinutes(
  fajr: 290,
  sunrise: 365,
  dhuhr: 715,
  asr: 940,
  maghrib: 1045,
  isha: 1120,
);

PlanBlockRule _rule(
  String id,
  PlanTimePoint start,
  PlanTimePoint end, {
  PlanRepeat repeat = const PlanRepeat(),
}) => PlanBlockRule(
  id: id,
  title: id,
  category: 'study',
  start: start,
  end: end,
  repeat: repeat,
);

PlanTimePoint _at(int hour, [int minute = 0]) =>
    PlanTimePoint(anchor: PlanAnchor.fixed, minutes: hour * 60 + minute);

DayPlan _plan(DateTime day, List<PlanBlockRule> rules) => buildDayPlan(
  day: day,
  rules: rules,
  yesterday: _prayers,
  today: _prayers,
  tomorrow: _prayers,
);

void main() {
  final saturday = DateTime(2026, 10, 31);

  test('blocks are sorted by start and only on their days', () {
    final plan = _plan(saturday, [
      _rule('late', _at(20), _at(21)),
      _rule('early', _at(8), _at(9)),
      _rule(
        'friday only',
        _at(10),
        _at(11),
        repeat: const PlanRepeat(weekdays: {DateTime.friday}),
      ),
    ]);
    expect(plan.blocks.map((b) => b.rule.id), ['early', 'late']);
    expect(plan.prayers[1].prayer, 'dhuhr');
  });

  test('a night block shows on its day and carries over into the next', () {
    final sleep = _rule(
      'sleep',
      _at(23),
      const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -10),
    );
    final plan = _plan(saturday, [sleep]);
    expect(plan.blocks, hasLength(2));

    final carried = plan.blocks.first;
    expect(carried.carriedOver, isTrue);
    expect(carried.span, const PlanBlockSpan(0, 280));
    expect(carried.statusDay, DateTime(2026, 10, 30));

    final tonight = plan.blocks.last;
    expect(tonight.carriedOver, isFalse);
    expect(tonight.span, const PlanBlockSpan(1380, 1440 + 280));
    expect(tonight.statusDay, saturday);
  });

  test('a one-off night block carries over only into the next day', () {
    final rule = _rule(
      'once',
      _at(22),
      _at(1),
      repeat: PlanRepeat(onDate: DateTime(2026, 10, 30)),
    );
    expect(
      _plan(saturday, [rule]).blocks.single.span,
      const PlanBlockSpan(0, 60),
    );
    expect(_plan(DateTime(2026, 11, 1), [rule]).blocks, isEmpty);
  });

  test('overlapping prayers and the running block', () {
    final plan = _plan(saturday, [
      _rule('study', _at(15), _at(16, 30)),
      _rule('focus', _at(16), _at(16, 20)),
    ]);
    expect(plan.blocks.first.overlappingPrayers, ['asr']);
    expect(plan.blockAt(15 * 60 + 10)?.rule.id, 'study');
    expect(plan.blockAt(16 * 60 + 5)?.rule.id, 'focus');
    expect(plan.blockAt(17 * 60), isNull);
  });

  test('Friday shows Jumu\'ah', () {
    final plan = _plan(DateTime(2026, 10, 30), const []);
    expect(plan.prayers.map((p) => p.prayer), contains('jumuah'));
  });
}
