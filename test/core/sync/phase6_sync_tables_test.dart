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
        SyncTableNames.dhikrItems,
        SyncTableNames.readingItems,
      });

      expect(Phase6SyncTables.isAllowed(SyncTableNames.appSettings), isTrue);
      expect(
        Phase6SyncTables.isAllowed(SyncTableNames.trackerCategories),
        isTrue,
      );
      expect(Phase6SyncTables.isAllowed(SyncTableNames.trackerItems), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.dhikrItems), isTrue);
      expect(Phase6SyncTables.isAllowed(SyncTableNames.readingItems), isTrue);
    });

    test('rejects non-Phase-6 tables', () {
      for (final tableName in const [
        SyncTableNames.prayerLogs,
        SyncTableNames.dhikrLogs,
        SyncTableNames.reflectionLogs,
        SyncTableNames.reminderRules,
      ]) {
        expect(Phase6SyncTables.isAllowed(tableName), isFalse);
        expect(
          () => Phase6SyncTables.requireAllowed(tableName),
          throwsArgumentError,
        );
      }
    });
  });
}
