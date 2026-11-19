import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/domain/goal_rules.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/domain/goal_templates.dart';

final _created = DateTime.utc(2026, 11, 1);

PlanTask _task(
  String id, {
  DateTime? day,
  DateTime? doneAt,
  int sortOrder = 0,
  DateTime? deletedAt,
}) => PlanTask(
  id: id,
  remoteId: id,
  title: id,
  day: day,
  doneAt: doneAt,
  sortOrder: sortOrder,
  syncStatus: 'local_only',
  createdAt: _created,
  updatedAt: _created,
  deletedAt: deletedAt,
  version: 1,
);

GoalMilestone _step(String id, {DateTime? doneAt}) => GoalMilestone(
  id: id,
  remoteId: id,
  goalId: 'g',
  title: id,
  doneAt: doneAt,
  sortOrder: 0,
  syncStatus: 'local_only',
  createdAt: _created,
  updatedAt: _created,
  version: 1,
);

void main() {
  final today = DateTime(2026, 11, 1);
  final done = DateTime.utc(2026, 11, 1, 5);

  group('goalProgress', () {
    test('counts milestones when the goal has any', () {
      final progress = goalProgress(
        milestones: [
          _step('a', doneAt: done),
          _step('b'),
        ],
        tasks: [
          _task('t1', doneAt: done),
          _task('t2', doneAt: done),
        ],
      );
      expect(progress.fromMilestones, isTrue);
      expect(progress.done, 1);
      expect(progress.total, 2);
      expect(progress.ratio, 0.5);
    });

    test('counts tasks without milestones, skipping deleted ones', () {
      final progress = goalProgress(
        milestones: const [],
        tasks: [
          _task('t1', doneAt: done),
          _task('t2'),
          _task('t3', deletedAt: done),
        ],
      );
      expect(progress.fromMilestones, isFalse);
      expect(progress.done, 1);
      expect(progress.total, 2);
    });

    test('nothing to count gives no ratio', () {
      final progress = goalProgress(milestones: const [], tasks: const []);
      expect(progress.ratio, isNull);
    });
  });

  test('goalDaysLeft counts calendar days', () {
    expect(goalDaysLeft(null, today), isNull);
    expect(goalDaysLeft(DateTime(2026, 11, 1), today), 0);
    expect(goalDaysLeft(DateTime(2026, 11, 4), today), 3);
    expect(goalDaysLeft(DateTime(2026, 10, 30), today), -2);
    // Across the end of a month and a year.
    expect(goalDaysLeft(DateTime(2027, 1, 1), DateTime(2026, 12, 31)), 1);
  });

  group('taskBucket', () {
    test('sorts a task by its day and whether it is done', () {
      expect(taskBucket(_task('a'), today), TaskBucket.noDate);
      expect(taskBucket(_task('a', doneAt: done), today), TaskBucket.done);
      expect(
        taskBucket(_task('a', day: DateTime(2026, 11, 1)), today),
        TaskBucket.today,
      );
      expect(
        taskBucket(_task('a', day: DateTime(2026, 11, 2)), today),
        TaskBucket.upcoming,
      );
      expect(
        taskBucket(_task('a', day: DateTime(2026, 10, 31)), today),
        TaskBucket.overdue,
      );
      // A done task of an earlier day is not overdue.
      expect(
        taskBucket(
          _task('a', day: DateTime(2026, 10, 31), doneAt: done),
          today,
        ),
        TaskBucket.done,
      );
    });

    test('taskIsOnDay matches only its own day', () {
      final task = _task('a', day: DateTime(2026, 10, 31));
      expect(taskIsOnDay(task, DateTime(2026, 10, 31)), isTrue);
      expect(taskIsOnDay(task, today), isFalse);
      expect(taskIsOnDay(_task('b'), today), isFalse);
    });
  });

  test('sortedTasks puts open tasks first, then by day and order', () {
    final sorted = sortedTasks([
      _task('done', day: DateTime(2026, 11, 1), doneAt: done),
      _task('noDay'),
      _task('later', day: DateTime(2026, 11, 3)),
      _task('soon2', day: DateTime(2026, 11, 2), sortOrder: 2),
      _task('soon1', day: DateTime(2026, 11, 2), sortOrder: 1),
    ]);
    expect(sorted.map((t) => t.id), [
      'soon1',
      'soon2',
      'later',
      'noDay',
      'done',
    ]);
  });

  test('every goal template has both languages and steps', () {
    final keys = <String>{};
    for (final template in goalTemplates) {
      expect(keys.add(template.key), isTrue, reason: template.key);
      expect(template.title('bn'), isNotEmpty);
      expect(template.title('en'), isNotEmpty);
      expect(template.title('bn'), isNot(template.title('en')));
      expect(template.milestones, isNotEmpty);
      expect(template.days, greaterThan(0));
      for (final (bn, en) in template.milestones) {
        expect(bn.trim(), isNotEmpty);
        expect(en.trim(), isNotEmpty);
      }
    }
    expect(goalTemplateByKey('quran_khatm'), isNotNull);
    expect(goalTemplateByKey('missing'), isNull);
  });
}
