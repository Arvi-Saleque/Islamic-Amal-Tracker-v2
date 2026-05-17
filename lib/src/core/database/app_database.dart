import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_enums.dart';

part 'app_database.g.dart';
part 'database_connection.dart';
part 'tables/prayer_tables.dart';
part 'tables/tracker_tables.dart';
part 'tables/dua_tables.dart';
part 'tables/reminder_tables.dart';
part 'tables/kaza_tables.dart';
part 'tables/settings_tables.dart';

@DriftDatabase(
  tables: [
    PrayerDefinitions,
    PrayerLogs,
    TrackerCategories,
    TrackerItems,
    DailyAmalLogs,
    DhikrLogs,
    ReadingLogs,
    GunahLogs,
    DuaCategories,
    DuaEntries,
    DuaUserStates,
    ReminderRules,
    KazaTrackers,
    KazaLogs,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(duaCategories);
        await migrator.createTable(duaEntries);
        await migrator.createTable(duaUserStates);
      }
      if (from < 3) {
        await migrator.createTable(reminderRules);
      }
      if (from < 4) {
        await migrator.createTable(kazaTrackers);
        await migrator.createTable(kazaLogs);
      }
      if (from < 5) {
        await migrator.createTable(appSettings);
      }
      if (from < 6) {
        await migrator.addColumn(reminderRules, reminderRules.anchorPrayer);
        await migrator.addColumn(reminderRules, reminderRules.anchorOffset);
      }
      if (from < 7) {
        await migrator.addColumn(trackerItems, trackerItems.routineSlot);
      }
    },
  );
}
