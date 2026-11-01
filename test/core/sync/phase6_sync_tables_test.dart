import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/phase6_sync_tables.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

void main() {
  group('Phase6SyncTables', () {
    test('allows only Backend Phase 6 tables', () {
      expect(Phase6SyncTables.allowed, {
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
        SyncTableNames.lifeCategories,
        SyncTableNames.planBlocks,
        SyncTableNames.blockDayStatuses,
        SyncTableNames.goals,
        SyncTableNames.goalMilestones,
        SyncTableNames.planTasks,
        SyncTableNames.weeklyReviews,
        SyncTableNames.focusSessions,
      });

      expect(Phase6SyncTables.isAllowed(SyncTableNames.appSettings), isTrue);
      expect(
        Phase6SyncTables.isAllowed(SyncTableNames.trackerCategories),
        isTrue,
      );
      expect(Phase6SyncTables.isAllowed(SyncTableNames.trackerItems), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.dailyAmalLogs), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.dhikrItems), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.dhikrLogs), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.readingItems), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.readingLogs), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.prayerLogs), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.kazaTrackers), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.kazaLogs), isTrue);
      expect(
        Phase6SyncTables.isAllowed(SyncTableNames.reminderCategories),
        isTrue,
      );
      expect(Phase6SyncTables.isAllowed(SyncTableNames.reminderRules), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.duaUserStates), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.reflectionLogs), isTrue);
    });

    test('rejects non-Phase-6 tables', () {
      for (final tableName in const ['fake_unsupported_table']) {
        expect(Phase6SyncTables.isAllowed(tableName), isFalse);
        expect(
          () => Phase6SyncTables.requireAllowed(tableName),
          throwsArgumentError,
        );
      }
    });
  });
}
