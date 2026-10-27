import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/core/restore/application/bootstrap_restore_audit_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  late AppDatabase database;
  late SyncMetadataDao metadataDao;
  late ProviderContainer container;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await Migrator(database).createAll();
    metadataDao = SyncMetadataDao(database);
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );
  });

  tearDown(() async {
    await database.close();
    container.dispose();
  });

  test(
    'bootstrapRestoreAuditProvider computes correct stats from database',
    () async {
      // 1. Setup metadata
      await metadataDao.setValue(
        SyncMetadataKeys.bootstrapAuditPagesFetched,
        '2',
      );
      await metadataDao.setValue(
        SyncMetadataKeys.bootstrapAuditRowsFetchedJson,
        jsonEncode({'daily_amal_logs': 5, 'tracker_items': 2}),
      );
      await metadataDao.setValue(
        SyncMetadataKeys.bootstrapAuditRowsAppliedJson,
        jsonEncode({'daily_amal_logs': 4, 'tracker_items': 2}),
      );
      await metadataDao.setValue(
        SyncMetadataKeys.bootstrapAuditRowsFailedJson,
        jsonEncode({'daily_amal_logs': 1, 'tracker_items': 0}),
      );

      // 2. Insert test data
      // Two tracker items
      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: 'item_1',
              categoryId: 'cat_1',
              title: 'Title P13 match',
              trackerType: 'boolean',
              section: 'daily_amal',
              iconKey: 'icon',
              colorToken: 'color',
              sortOrder: 0,
            ),
          );
      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: 'item_2',
              categoryId: 'cat_1',
              title: 'Title 2',
              trackerType: 'boolean',
              section: 'daily_amal',
              iconKey: 'icon',
              colorToken: 'color',
              sortOrder: 1,
            ),
          );

      // Daily amal logs:
      // log_1: linked to item_1, deleted_at is null, today
      // log_2: linked to item_2, deleted_at is not null, yesterday
      // log_3: ORPHAN (linked to item_3 which does not exist)

      // Calendar days on the local clock, as the audit counts "today". A
      // UTC date was a day behind between local midnight and 06:00 (Dhaka).
      final clock = DateTime.now();
      final now = DateTime(clock.year, clock.month, clock.day);
      final yesterday = DateTime(clock.year, clock.month, clock.day - 1);

      await database
          .into(database.dailyAmalLogs)
          .insert(
            DailyAmalLogsCompanion.insert(
              id: 'log_1',
              trackerItemId: 'item_1',
              logDate: now,
            ),
          );
      await database
          .into(database.dailyAmalLogs)
          .insert(
            DailyAmalLogsCompanion.insert(
              id: 'log_2',
              trackerItemId: 'item_2',
              logDate: yesterday,
              deletedAt: Value(now),
            ),
          );
      await database
          .into(database.dailyAmalLogs)
          .insert(
            DailyAmalLogsCompanion.insert(
              id: 'log_3',
              trackerItemId: 'item_missing',
              logDate: now,
            ),
          );

      // 3. Read provider
      final subscription = container.listen(
        bootstrapRestoreAuditProvider.future,
        (_, _) {},
      );
      final audit = await subscription.read();

      // 4. Assert
      expect(audit.pagesFetched, 2);

      // Check table stats
      final amalStats = audit.tableStats['daily_amal_logs']!;
      expect(amalStats.fetchedFromCloud, 5);
      expect(amalStats.appliedToDrift, 4);
      expect(amalStats.failedToApply, 1);
      expect(amalStats.localTotalCount, 3); // log_1, log_2, log_3
      expect(
        amalStats.localActiveCount,
        2,
      ); // log_1, log_3 (deleted_at is null)

      final itemStats = audit.tableStats['tracker_items']!;
      expect(itemStats.localTotalCount, 2);

      // Check orphans
      expect(audit.orphanedDailyAmalLogs, 1); // log_3

      // Check P13 search
      expect(audit.p13SearchMatches.length, 1);
      expect(audit.p13SearchMatches.first.tableName, 'tracker_items');
      expect(audit.p13SearchMatches.first.id, 'item_1');
      expect(audit.p13SearchMatches.first.matchText, 'Title P13 match');

      // Check Date stats (min/max should match our inserted logs)
      final dateStats = audit.dateStats['daily_amal_logs']!;
      expect(
        dateStats.minDate,
        DateTime(yesterday.year, yesterday.month, yesterday.day),
      );
      expect(dateStats.maxDate, DateTime(now.year, now.month, now.day));
      expect(dateStats.todayCount, 2); // log_1, log_3 are today
    },
  );
}
