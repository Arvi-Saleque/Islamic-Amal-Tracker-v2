import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/focus/domain/time_stats.dart';
import 'package:islamic_amal_tracker_v2/src/features/focus/presentation/time_stats_providers.dart';

FocusSession _session(
  String id,
  DateTime day,
  int minutes, {
  String? category,
  DateTime? startedAt,
  DateTime? deletedAt,
}) => FocusSession(
  id: id,
  remoteId: id,
  day: day,
  mode: startedAt == null ? 'manual' : 'countdown',
  source: startedAt == null ? 'manual' : 'timer',
  startedAt: startedAt,
  focusSeconds: minutes * 60,
  category: category,
  interruptions: 0,
  syncStatus: 'local_only',
  createdAt: DateTime.utc(2026, 11, 1),
  updatedAt: DateTime.utc(2026, 11, 1),
  deletedAt: deletedAt,
  version: 1,
);

PlanTask _task(
  String id,
  DateTime? day,
  int? estimate, {
  String? goalId,
  String? category,
}) => PlanTask(
  id: id,
  remoteId: id,
  title: id,
  goalId: goalId,
  day: day,
  estimateMinutes: estimate,
  category: category,
  sortOrder: 0,
  syncStatus: 'local_only',
  createdAt: DateTime.utc(2026, 11, 1),
  updatedAt: DateTime.utc(2026, 11, 1),
  version: 1,
);

Goal _goal(String id, String? category) => Goal(
  id: id,
  remoteId: id,
  title: id,
  category: category,
  sortOrder: 0,
  isArchived: false,
  syncStatus: 'local_only',
  createdAt: DateTime.utc(2026, 11, 1),
  updatedAt: DateTime.utc(2026, 11, 1),
  version: 1,
);

void main() {
  final d1 = DateTime(2026, 11, 1);
  final d2 = DateTime(2026, 11, 2);
  final d3 = DateTime(2026, 11, 3);

  test('planned time: own blocks plus task estimates of that day', () {
    final planned = plannedForDay(
      day: d2,
      blocks: const [('study', 120), ('health', 30)],
      tasks: [
        _task('a', d2, 45, goalId: 'g'),
        _task('b', d2, 20, category: 'study'),
        _task('c', d3, 60, category: 'study'),
        _task('d', d2, null, category: 'study'),
        _task('e', null, 30, category: 'study'),
      ],
      goalsById: {'g': _goal('g', 'skill')},
    );
    expect(planned, {'study': 140, 'health': 30, 'skill': 45});
  });

  test('stats: actual, planned and targets by category', () {
    final stats = timeStats(
      days: [d1, d2],
      sessions: [
        _session('1', d1, 60, category: 'study'),
        _session(
          '2',
          d2,
          90,
          category: 'study',
          startedAt: DateTime(2026, 11, 2, 9, 10),
        ),
        _session('3', d2, 20, startedAt: DateTime(2026, 11, 2, 21)),
        _session('4', d3, 500, category: 'study'),
        _session(
          '5',
          d2,
          999,
          category: 'study',
          deletedAt: DateTime.utc(2026, 11, 2),
        ),
      ],
      plannedByDay: {
        d2: {'study': 120, 'health': 30},
      },
      targets: {'study': 180, 'family': 60},
      today: d2,
    );
    expect(stats.totalSeconds, (60 + 90 + 20) * 60);
    expect(stats.days.map((d) => d.totalSeconds), [3600, 110 * 60]);
    final byKey = {for (final c in stats.categories) c.category: c};
    expect(byKey.keys.first, 'study', reason: 'most time first');
    expect(byKey['study']!.actualSeconds, 150 * 60);
    expect(byKey['study']!.plannedMinutes, 120);
    expect(byKey['study']!.targetMinutes, 360);
    expect(byKey['study']!.goalMinutes, 360);
    expect(byKey['health']!.goalMinutes, 30, reason: 'no target: the plan');
    expect(byKey['family']!.actualSeconds, 0);
    expect(byKey[timeNoCategory]!.goalMinutes, isNull);
    expect(stats.bestHour, 9);
    expect(stats.plannedMinutes, 150);
  });

  test('the streak counts days with focus up to today', () {
    final byDay = focusByDay([_session('1', d1, 10), _session('2', d2, 10)]);
    expect(focusStreak(byDay, d2), 2);
    expect(focusStreak(byDay, d3), 2, reason: 'today has none yet');
    expect(focusStreak(byDay, DateTime(2026, 11, 4)), 0);
  });

  test('routine and time score: average of the parts that apply', () {
    expect(
      routineTimeScore(
        blocks: 4,
        blocksDone: 2,
        blocksPartial: 2,
        goalMinutes: 120,
        actualSeconds: 60 * 60,
      ),
      closeTo((0.75 + 0.5) / 2, 1e-9),
    );
    expect(
      routineTimeScore(
        blocks: 0,
        blocksDone: 0,
        blocksPartial: 0,
        goalMinutes: 60,
        actualSeconds: 120 * 60,
      ),
      1.0,
    );
    expect(
      routineTimeScore(
        blocks: 0,
        blocksDone: 0,
        blocksPartial: 0,
        goalMinutes: 0,
        actualSeconds: 600,
      ),
      isNull,
    );
  });

  test('targets setting: only positive minutes, broken text = none', () {
    expect(decodeFocusTargets(null), isEmpty);
    expect(decodeFocusTargets('x'), isEmpty);
    expect(decodeFocusTargets('{"study": 240, "health": 0, "x": "a"}'), {
      'study': 240,
    });
    expect(
      decodeFocusTargets(encodeFocusTargets({'study': 120, 'family': 0})),
      {'study': 120},
    );
  });
}
