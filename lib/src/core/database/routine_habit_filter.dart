import 'package:drift/drift.dart';

import 'app_database.dart';
import 'database_enums.dart';

// Routine habits (2026-11-18) are tracker items of `TrackerSection.habit`
// ticked in daily_amal_logs. They are not amal: the amal list, amal stats,
// Home, partner stats and smart reminders leave their logs out with
// [notRoutineHabitItem].

/// The icon key of the hidden daily-amal category habits belong to (the
/// server takes only the four sections for categories). The amal category
/// lists leave it out.
const routineHabitCategoryIconKey = 'routine_habit';

/// True for a log whose tracker item ([itemIdColumn]) is not a routine
/// habit.
Expression<bool> notRoutineHabitItem(
  AppDatabase database,
  Expression<String> itemIdColumn,
) {
  final habits = database.selectOnly(database.trackerItems)
    ..addColumns([database.trackerItems.id])
    ..where(database.trackerItems.section.equals(TrackerSection.habit.value));
  return itemIdColumn.isNotInQuery(habits);
}
