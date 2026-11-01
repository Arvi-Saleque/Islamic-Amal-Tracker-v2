import 'sync_table_names.dart';

abstract final class Phase6SyncTables {
  const Phase6SyncTables._();

  static const List<String> hierarchy = [
    SyncTableNames.appSettings,
    SyncTableNames.trackerCategories,
    SyncTableNames.trackerItems,
    SyncTableNames.dailyAmalLogs,
    SyncTableNames.dhikrItems,
    SyncTableNames.dhikrLogs,
    SyncTableNames.readingItems,
    SyncTableNames.readingLogs,
    SyncTableNames.prayerLogs,
    SyncTableNames.kazaTrackers,
    SyncTableNames.kazaLogs,
    SyncTableNames.reminderCategories,
    SyncTableNames.reminderRules,
    SyncTableNames.duaUserStates,
    SyncTableNames.reflectionLogs,
    // Day planner: parents first.
    SyncTableNames.lifeCategories,
    SyncTableNames.planBlocks,
    SyncTableNames.blockDayStatuses,
    SyncTableNames.goals,
    SyncTableNames.goalMilestones,
    SyncTableNames.planTasks,
    SyncTableNames.weeklyReviews,
    SyncTableNames.focusSessions,
  ];

  static final Set<String> allowed = hierarchy.toSet();

  static bool isAllowed(String tableName) => allowed.contains(tableName);

  static void requireAllowed(String tableName) {
    if (!isAllowed(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed in Backend Phase 6 push sync.',
      );
    }
  }
}
