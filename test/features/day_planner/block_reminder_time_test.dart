import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/block_reminder_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/presentation/block_reminders.dart';

const _nine = PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 9 * 60);
const _afterDhuhr = PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 20);

PlanBlockRule _rule(PlanTimePoint start, PlanRepeat repeat) => PlanBlockRule(
  id: 'b1',
  title: 'Math',
  category: 'study',
  start: start,
  end: const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 0),
  repeat: repeat,
);

void main() {
  group('lead', () {
    test('fixed start: minutes before, after and across midnight', () {
      expect(
        blockReminderLead(
          _nine,
          const BlockReminderTime(PlanAnchor.fixed, 530),
        ),
        10,
      );
      expect(
        blockReminderLead(
          _nine,
          const BlockReminderTime(PlanAnchor.fixed, 545),
        ),
        -5,
      );
      // Block at 00:05, reminder at 23:55 the evening before.
      expect(
        blockReminderLead(
          const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 5),
          const BlockReminderTime(PlanAnchor.fixed, 1435),
        ),
        10,
      );
    });

    test('prayer start: offsets compare, another anchor does not', () {
      expect(
        blockReminderLead(
          _afterDhuhr,
          const BlockReminderTime(PlanAnchor.dhuhr, 5),
        ),
        15,
      );
      expect(
        blockReminderLead(
          _afterDhuhr,
          const BlockReminderTime(PlanAnchor.asr, -10),
        ),
        isNull,
      );
      expect(
        blockReminderLead(_nine, const BlockReminderTime(PlanAnchor.dhuhr, 0)),
        isNull,
      );
    });

    test('the reminder follows a moved block with the same lead', () {
      expect(
        blockReminderAt(_afterDhuhr, 15),
        const BlockReminderTime(PlanAnchor.dhuhr, 5),
      );
      expect(
        blockReminderAt(
          const PlanTimePoint(anchor: PlanAnchor.maghrib, minutes: 0),
          10,
        ),
        const BlockReminderTime(PlanAnchor.maghrib, -10),
      );
      expect(
        blockReminderAt(
          const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 5),
          10,
        ),
        const BlockReminderTime(PlanAnchor.fixed, 1435),
      );
    });
  });

  test('weekdays: fixed blocks pass their days, prayer blocks ring daily', () {
    expect(blockReminderWeekdays(_rule(_nine, const PlanRepeat())), isEmpty);
    expect(
      blockReminderWeekdays(
        _rule(_nine, const PlanRepeat(weekdays: PlanRepeat.exceptFriday)),
      ),
      [1, 2, 3, 4, 6, 7],
    );
    expect(
      blockReminderWeekdays(
        _rule(_afterDhuhr, const PlanRepeat(weekdays: {1, 3})),
      ),
      isEmpty,
    );
    expect(blockCanHaveReminder(const PlanRepeat()), isTrue);
    expect(
      blockCanHaveReminder(PlanRepeat(onDate: DateTime(2026, 11, 2))),
      isFalse,
    );
  });

  group('reminder rule in block terms', () {
    late AppDatabase database;

    setUp(() => database = AppDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() => database.close());

    Future<ReminderRule> insert(ReminderRulesCompanion row) async {
      await database.into(database.reminderRules).insert(row);
      return database.select(database.reminderRules).getSingle();
    }

    ReminderRulesCompanion base() => ReminderRulesCompanion.insert(
      id: 'r1',
      targetType: 'custom',
      targetId: 'b1',
      title: 'Math',
    );

    test('fixed time', () async {
      final rule = await insert(
        base().copyWith(
          scheduleType: const Value('fixed_time'),
          hour: const Value(8),
          minute: const Value(50),
        ),
      );
      expect(
        blockReminderTimeOf(rule),
        const BlockReminderTime(PlanAnchor.fixed, 530),
      );
    });

    test('before and after a prayer start (offset stored unsigned)', () async {
      final before = await insert(
        base().copyWith(
          scheduleType: const Value('before_prayer_start'),
          prayerName: const Value('maghrib'),
          offsetMinutes: const Value(10),
        ),
      );
      expect(
        blockReminderTimeOf(before),
        const BlockReminderTime(PlanAnchor.maghrib, -10),
      );
      await database.delete(database.reminderRules).go();
      final after = await insert(
        base().copyWith(
          scheduleType: const Value('after_prayer_start'),
          anchorPrayer: const Value('sunset'),
          anchorOffset: const Value(5),
        ),
      );
      expect(
        blockReminderTimeOf(after),
        const BlockReminderTime(PlanAnchor.maghrib, 5),
      );
    });

    test('jamaah and prayer-end reminders cannot follow a block', () async {
      final rule = await insert(
        base().copyWith(
          scheduleType: const Value('before_jamaah'),
          prayerName: const Value('dhuhr'),
          offsetMinutes: const Value(10),
        ),
      );
      expect(blockReminderTimeOf(rule), isNull);
    });
  });
}
