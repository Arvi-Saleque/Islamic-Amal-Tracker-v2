import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/data/weekly_review_settings.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/domain/weekly_review_rules.dart';

// 2026-10-31 is a Saturday, 2026-11-06 a Friday.
final _sat = DateTime(2026, 10, 31);
final _fri = DateTime(2026, 11, 6);

PlanTask _task(
  String id, {
  DateTime? day,
  DateTime? doneAt,
  String? goalId,
  DateTime? deletedAt,
}) => PlanTask(
  id: id,
  remoteId: id,
  title: id,
  goalId: goalId,
  day: day,
  doneAt: doneAt,
  sortOrder: 0,
  syncStatus: 'local_only',
  createdAt: DateTime.utc(2026, 10, 1),
  updatedAt: DateTime.utc(2026, 10, 1),
  deletedAt: deletedAt,
  version: 1,
);

Goal _goal(String id, {DateTime? target, DateTime? completedAt}) => Goal(
  id: id,
  remoteId: id,
  title: id,
  targetDate: target,
  completedAt: completedAt,
  sortOrder: 0,
  isArchived: false,
  syncStatus: 'local_only',
  createdAt: DateTime.utc(2026, 10, 1),
  updatedAt: DateTime.utc(2026, 10, 1),
  version: 1,
);

void main() {
  group('weeks', () {
    test('a Friday review week runs Saturday to Friday', () {
      for (var i = 0; i < 7; i++) {
        final day = DateTime(2026, 10, 31 + i);
        final week = reviewWeekContaining(day, DateTime.friday);
        expect(week.start, _sat, reason: '$day');
        expect(week.end, _fri, reason: '$day');
        expect(week.days, hasLength(7));
      }
    });

    test('the day after the review day looks back at the week just ended', () {
      expect(reviewWeekFor(_fri, DateTime.friday).start, _sat);
      final nextSat = DateTime(2026, 11, 7);
      expect(reviewWeekFor(nextSat, DateTime.friday).start, _sat);
      final sunday = DateTime(2026, 11, 8);
      expect(reviewWeekFor(sunday, DateTime.friday).start, nextSat);
    });

    test('another review day moves the week with it', () {
      final week = reviewWeekContaining(DateTime(2026, 11, 4), DateTime.sunday);
      expect(week.start, DateTime(2026, 11, 2));
      expect(week.end, DateTime(2026, 11, 8));
      expect(week.end.weekday, DateTime.sunday);
    });

    test('the card shows on the review day and the day after', () {
      expect(isReviewCardDay(_fri, DateTime.friday), isTrue);
      expect(isReviewCardDay(DateTime(2026, 11, 7), DateTime.friday), isTrue);
      expect(isReviewCardDay(DateTime(2026, 11, 8), DateTime.friday), isFalse);
      expect(isReviewCardDay(DateTime(2026, 11, 5), DateTime.friday), isFalse);
      // Sunday review: Sunday and Monday.
      expect(isReviewCardDay(DateTime(2026, 11, 9), DateTime.sunday), isTrue);
    });

    test('next review day is today when today is the review day', () {
      expect(nextReviewDay(_fri, DateTime.friday), _fri);
      expect(nextReviewDay(_sat, DateTime.friday), _fri);
      expect(
        nextReviewDay(DateTime(2026, 11, 7), DateTime.friday),
        DateTime(2026, 11, 13),
      );
    });
  });

  group('summary', () {
    final week = reviewWeekContaining(_sat, DateTime.friday);

    test('counts the week and lists what is left', () {
      final summary = weeklySummary(
        week: week,
        goals: [
          _goal('flutter', target: DateTime(2026, 11, 10)),
          _goal('old', completedAt: DateTime(2026, 10, 1, 8)),
          _goal('reached', completedAt: DateTime(2026, 11, 3, 8)),
        ],
        milestones: const [],
        tasks: [
          _task(
            'done-in-week',
            day: DateTime(2026, 11, 2),
            doneAt: DateTime(2026, 11, 2, 9),
            goalId: 'flutter',
          ),
          _task(
            'done-early-task',
            day: DateTime(2026, 11, 20),
            doneAt: DateTime(2026, 11, 1, 9),
          ),
          _task(
            'open-this-week',
            day: DateTime(2026, 11, 4),
            goalId: 'flutter',
          ),
          _task('open-older', day: DateTime(2026, 10, 20)),
          _task('later', day: DateTime(2026, 11, 12)),
          _task('no-day'),
          _task(
            'gone',
            day: DateTime(2026, 11, 3),
            deletedAt: DateTime.utc(2026, 11, 3),
          ),
        ],
        blockStatuses: const ['done', 'done', 'partial', 'skipped'],
      );

      expect(summary.tasksDone, 2);
      expect(summary.tasksPlanned, 2);
      expect(summary.leftover.map((t) => t.id), [
        'open-older',
        'open-this-week',
      ]);
      expect(summary.goals.map((g) => g.goal.id), ['flutter', 'reached']);
      final flutter = summary.goals.first;
      expect(flutter.doneThisWeek, 1);
      expect(flutter.open, 1);
      expect(flutter.daysLeft, 4);
      expect(flutter.isDueSoon, isTrue);
      expect(flutter.isOverdue, isFalse);
      expect(summary.goalsReached, 1);
      expect(summary.blocksDone, 2);
      expect(summary.blocksPartial, 1);
      expect(summary.blocksSkipped, 1);
      expect(summary.isEmpty, isFalse);
    });

    test('an empty week is empty', () {
      final summary = weeklySummary(
        week: week,
        goals: const [],
        milestones: const [],
        tasks: [_task('no-day')],
      );
      expect(summary.isEmpty, isTrue);
    });
  });

  group('settings and notifications', () {
    test('a missing or broken setting means the defaults', () {
      expect(WeeklyReviewSettings.decode(null), const WeeklyReviewSettings());
      expect(WeeklyReviewSettings.decode('x'), const WeeklyReviewSettings());
      const custom = WeeklyReviewSettings(
        notify: false,
        day: DateTime.sunday,
        minute: 600,
      );
      expect(WeeklyReviewSettings.decode(custom.encode()), custom);
      expect(
        WeeklyReviewSettings.decode('{"day": 9, "minute": -1}'),
        const WeeklyReviewSettings(),
      );
    });

    List<DateTime> plan({
      WeeklyReviewSettings settings = const WeeklyReviewSettings(),
      required DateTime now,
      bool usesGoals = true,
      Set<DateTime> closed = const {},
    }) => [
      for (final notice in planWeeklyReviewNotices(
        settings: settings,
        now: now,
        usesGoals: usesGoals,
        closedWeeks: closed,
        title: 't',
        body: 'b',
      ))
        notice.at,
    ];

    test('the next two review days at the chosen time', () {
      expect(plan(now: DateTime(2026, 11, 1, 10)), [
        DateTime(2026, 11, 6, 21),
        DateTime(2026, 11, 13, 21),
      ]);
    });

    test('a passed time, a finished week, off, or no goals: nothing', () {
      expect(plan(now: DateTime(2026, 11, 6, 22)), [
        DateTime(2026, 11, 13, 21),
        DateTime(2026, 11, 20, 21),
      ]);
      expect(plan(now: DateTime(2026, 11, 1, 10), closed: {_sat}), [
        DateTime(2026, 11, 13, 21),
        DateTime(2026, 11, 20, 21),
      ]);
      expect(
        plan(
          now: DateTime(2026, 11, 1),
          settings: const WeeklyReviewSettings(notify: false),
        ),
        isEmpty,
      );
      expect(plan(now: DateTime(2026, 11, 1), usesGoals: false), isEmpty);
    });

    test('notification ids are stable per week and apart from each other', () {
      final notices = planWeeklyReviewNotices(
        settings: const WeeklyReviewSettings(),
        now: DateTime(2026, 11, 1),
        usesGoals: true,
        closedWeeks: const {},
        title: 't',
        body: 'b',
      );
      expect(notices.first.weekStart, '2026-10-31');
      expect(notices.first.id, isNot(notices.last.id));
      expect(notices.first.id, greaterThanOrEqualTo(0x5e000000));
    });
  });
}
