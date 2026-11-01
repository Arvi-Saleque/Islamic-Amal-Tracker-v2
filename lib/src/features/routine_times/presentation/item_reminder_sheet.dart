import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../day_planner/presentation/block_reminders.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../domain/routine_time.dart';
import '../routine_times_providers.dart';

/// Where a new reminder of an item starts: the start of its first routine
/// time (null for an item in no time).
ReminderStart? itemReminderStart(String? routineSlot, List<RoutineTime> times) {
  final time = firstRoutineTimeOf(routineSlot, times);
  return time == null ? null : reminderStartAt(time.start);
}

/// The reminder sheet of a tracker [item] (amal, dhikr, reading,
/// reflection): its [reminder], or a new one starting when the item's
/// routine time starts.
Future<void> showItemReminderSheet(
  BuildContext context, {
  required TrackerItem item,
  required String title,
  required Color accent,
  ReminderRule? reminder,
}) {
  final start = itemReminderStart(
    item.routineSlot,
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(routineTimesForPickersProvider),
  );
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => ReminderSheet(
      targetType: ReminderTargetType.trackerItem,
      targetId: item.id,
      title: title,
      accentColor: accent,
      icon: Icons.notifications_active_outlined,
      reminder: reminder,
      initialScheduleType: start?.scheduleType,
      initialHour: start?.hour,
      initialMinute: start?.minute,
      initialPrayerAnchor: start?.prayer,
      initialOffsetMinutes: start?.offset,
      initialWeekdays: start?.weekdays,
    ),
  );
}
