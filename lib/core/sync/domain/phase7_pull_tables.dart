import 'sync_table_names.dart';

abstract final class Phase7PullTables {
  const Phase7PullTables._();

  static const Set<String> allowed = {
    SyncTableNames.appSettings,
    SyncTableNames.trackerCategories,
    SyncTableNames.trackerItems,
    SyncTableNames.dailyAmalLogs,
    SyncTableNames.dhikrItems,
    SyncTableNames.dhikrLogs,
    SyncTableNames.readingItems,
    SyncTableNames.readingLogs,
    SyncTableNames.reflectionLogs,
    SyncTableNames.prayerLogs,
    SyncTableNames.kazaTrackers,
    SyncTableNames.kazaLogs,
    SyncTableNames.reminderCategories,
    SyncTableNames.reminderRules,
    SyncTableNames.duaUserStates,
  };

  static const List<String> applyOrder = [
    SyncTableNames.appSettings,
    SyncTableNames.trackerCategories,
    SyncTableNames.trackerItems,
    SyncTableNames.dailyAmalLogs,
    SyncTableNames.dhikrItems,
    SyncTableNames.dhikrLogs,
    SyncTableNames.readingItems,
    SyncTableNames.readingLogs,
    SyncTableNames.reflectionLogs,
    SyncTableNames.prayerLogs,
    SyncTableNames.kazaTrackers,
    SyncTableNames.kazaLogs,
    SyncTableNames.reminderCategories,
    SyncTableNames.reminderRules,
    SyncTableNames.duaUserStates,
  ];

  static bool isAllowed(String tableName) => allowed.contains(tableName);

  static void requireAllowed(String tableName) {
    if (!isAllowed(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed in Backend Phase 7 pull sync.',
      );
    }
  }

  static int applyPriority(String tableName) {
    final index = applyOrder.indexOf(tableName);
    if (index == -1) {
      requireAllowed(tableName);
    }
    return index;
  }
}
