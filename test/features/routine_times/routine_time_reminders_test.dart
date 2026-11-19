import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/block_reminder_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/presentation/block_reminders.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/presentation/item_reminder_sheet.dart';

const _ownId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

void main() {
  final times = resolveRoutineTimes(const [
    PlanBlockRule(
      id: _ownId,
      remoteId: _ownId,
      title: 'Math',
      category: 'study',
      start: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 8 * 60 + 30),
      end: PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 0),
      repeat: PlanRepeat(weekdays: PlanRepeat.exceptFriday),
    ),
  ]);

  test('a built-in time reminds under routine:<key>, an own time by id', () {
    final fajr = times.firstWhere((t) => t.builtin == RoutineSlot.afterFajr);
    expect(blockReminderTargetId(fajr.toEditableRule()), 'routine:after_fajr');
    expect(
      blockReminderTargetId(fajr.toPlanRules().single),
      'routine:after_fajr',
    );
    expect(blockReminderTargetId(times.last.toEditableRule()), _ownId);
  });

  test('a new reminder starts at the time\'s start', () {
    final fajr = times.firstWhere((t) => t.builtin == RoutineSlot.afterFajr);
    final atFajr = reminderStartAt(fajr.start);
    expect(atFajr.scheduleType, ReminderScheduleType.afterPrayerStart.value);
    expect(atFajr.prayer, 'fajr');
    expect(atFajr.offset, 20);
    expect(atFajr.hour, isNull);

    final tahajjud = reminderStartAt(
      times.firstWhere((t) => t.builtin == RoutineSlot.tahajjud).start,
    );
    expect(tahajjud.scheduleType, ReminderScheduleType.beforePrayerStart.value);
    // The night's last third can't move a reminder: a usual third before
    // Fajr (routine times plan, 2026-11-19).
    expect(tahajjud.offset, 220);

    final own = times.last.toEditableRule();
    final atOwn = reminderStartAt(
      own.start,
      weekdays: blockReminderWeekdays(own),
    );
    expect(atOwn.scheduleType, ReminderScheduleType.fixedTime.value);
    expect((atOwn.hour, atOwn.minute), (8, 30));
    expect(atOwn.weekdays, [1, 2, 3, 4, 6, 7]);
  });

  test("an item's reminder starts at its first time", () {
    expect(itemReminderStart('time:gone,after_isha', times)?.prayer, 'isha');
    expect(itemReminderStart('time:$_ownId', times)?.hour, 8);
    expect(itemReminderStart(null, times), isNull);
  });
}
