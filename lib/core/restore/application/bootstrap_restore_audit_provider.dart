import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_metadata_dao.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/utils/app_date_utils.dart';
import '../domain/bootstrap_restore_audit.dart';

final bootstrapRestoreAuditProvider =
    FutureProvider.autoDispose<BootstrapRestoreAudit>((ref) async {
      final db = ref.watch(appDatabaseProvider);
      final metadataDao = SyncMetadataDao(db);

      final pagesFetchedStr = await metadataDao.getValue(
        SyncMetadataKeys.bootstrapAuditPagesFetched,
      );
      final rowsFetchedStr = await metadataDao.getValue(
        SyncMetadataKeys.bootstrapAuditRowsFetchedJson,
      );
      final rowsAppliedStr = await metadataDao.getValue(
        SyncMetadataKeys.bootstrapAuditRowsAppliedJson,
      );
      final rowsFailedStr = await metadataDao.getValue(
        SyncMetadataKeys.bootstrapAuditRowsFailedJson,
      );

      final int pagesFetched = int.tryParse(pagesFetchedStr ?? '0') ?? 0;
      final Map<String, dynamic> rowsFetched = rowsFetchedStr != null
          ? jsonDecode(rowsFetchedStr)
          : {};
      final Map<String, dynamic> rowsApplied = rowsAppliedStr != null
          ? jsonDecode(rowsAppliedStr)
          : {};
      final Map<String, dynamic> rowsFailed = rowsFailedStr != null
          ? jsonDecode(rowsFailedStr)
          : {};

      final tables = [
        'app_settings',
        'tracker_categories',
        'tracker_items',
        'daily_amal_logs',
        'dhikr_items',
        'dhikr_logs',
        'reading_items',
        'reading_logs',
        'dua_user_states',
        'prayer_logs',
        'kaza_trackers',
        'kaza_logs',
        'reminder_categories',
        'reminder_rules',
      ];

      final Map<String, TableAuditStats> tableStats = {};

      for (final table in tables) {
        final fetched = (rowsFetched[table] as num?)?.toInt() ?? 0;
        final applied = (rowsApplied[table] as num?)?.toInt() ?? 0;
        final failed = (rowsFailed[table] as num?)?.toInt() ?? 0;

        int localTotal = 0;
        try {
          final countResult = await db
              .customSelect('SELECT COUNT(*) as c FROM $table')
              .getSingle();
          localTotal = countResult.read<int>('c');
        } catch (_) {}

        int localActive = 0;
        try {
          final activeResult = await db
              .customSelect(
                'SELECT COUNT(*) as c FROM $table WHERE deleted_at IS NULL',
              )
              .getSingle();
          localActive = activeResult.read<int>('c');
        } catch (_) {
          localActive = localTotal;
        }

        tableStats[table] = TableAuditStats(
          fetchedFromCloud: fetched,
          appliedToDrift: applied,
          failedToApply: failed,
          localTotalCount: localTotal,
          localActiveCount: localActive,
        );
      }

      // Count orphans
      Future<int> countOrphans(
        String table,
        String fkCol,
        String parentTable,
      ) async {
        final res = await db.customSelect('''
      SELECT COUNT(*) as c 
      FROM $table t 
      LEFT JOIN $parentTable p ON t.$fkCol = p.id 
      WHERE p.id IS NULL
    ''').getSingle();
        return res.read<int>('c');
      }

      final orphanedDailyAmalLogs = await countOrphans(
        'daily_amal_logs',
        'tracker_item_id',
        'tracker_items',
      );
      final orphanedDhikrLogs = await countOrphans(
        'dhikr_logs',
        'tracker_item_id',
        'tracker_items',
      );
      final orphanedReadingLogs = await countOrphans(
        'reading_logs',
        'tracker_item_id',
        'tracker_items',
      );
      final orphanedReflectionLogs = await countOrphans(
        'gunah_logs',
        'tracker_item_id',
        'tracker_items',
      );
      // Kaza logs reference prayer_name, which is an enum string, not a foreign key to a table, skip orphaned check or do it differently.
      final orphanedKazaLogs = 0;
      // Prayer logs don't have tracker_item_id parent.
      final orphanedPrayerLogs = 0;

      // Date stats
      final Map<String, DateAuditStats> dateStats = {};
      final dateTables = [
        'daily_amal_logs',
        'dhikr_logs',
        'reading_logs',
        'prayer_logs',
        'kaza_logs',
        'gunah_logs',
      ];
      final now = DateTime.now();

      for (final table in dateTables) {
        final dateCol = (table == 'prayer_logs') ? 'prayer_date' : 'log_date';
        final minMax = await db.customSelect('''
      SELECT MIN($dateCol) as min_date, MAX($dateCol) as max_date
      FROM $table
    ''').getSingleOrNull();

        DateTime? minDate;
        DateTime? maxDate;
        if (minMax != null) {
          final minVal = minMax.readNullable<int>('min_date');
          final maxVal = minMax.readNullable<int>('max_date');
          if (minVal != null)
            minDate = DateTime.fromMillisecondsSinceEpoch(
              minVal * 1000,
              isUtc: true,
            );
          if (maxVal != null)
            maxDate = DateTime.fromMillisecondsSinceEpoch(
              maxVal * 1000,
              isUtc: true,
            );
        }

        // Count today's matches. Drift stores DateTime as unix epoch seconds.
        // Since log_date might be UTC midnight instead of local midnight, we just query raw bounds.
        final todayStart =
            AppDateUtils.dateOnly(now).millisecondsSinceEpoch ~/ 1000;
        final todayEnd = todayStart + 86400;

        final todayRes = await db
            .customSelect(
              '''
      SELECT COUNT(*) as c FROM $table 
      WHERE $dateCol >= ? AND $dateCol < ?
    ''',
              variables: [Variable<int>(todayStart), Variable<int>(todayEnd)],
            )
            .getSingle();

        final todayCount = todayRes.read<int>('c');

        dateStats[table] = DateAuditStats(
          minDate: minDate,
          maxDate: maxDate,
          malformedDateCount: 0,
          todayCount: todayCount,
        );
      }

      // P13 Search
      final List<SearchMatch> p13SearchMatches = [];
      Future<void> searchTable(String table, String col) async {
        final results = await db.customSelect('''
      SELECT id, $col as match_text FROM $table WHERE $col LIKE '%P13%'
    ''').get();
        for (final row in results) {
          p13SearchMatches.add(
            SearchMatch(
              tableName: table,
              id: row.read<String>('id'),
              matchText: row.read<String>('match_text'),
            ),
          );
        }
      }

      await searchTable('tracker_items', 'title');
      await searchTable('tracker_categories', 'name');

      return BootstrapRestoreAudit(
        pagesFetched: pagesFetched,
        tableStats: tableStats,
        dateStats: dateStats,
        orphanedDailyAmalLogs: orphanedDailyAmalLogs,
        orphanedDhikrLogs: orphanedDhikrLogs,
        orphanedReadingLogs: orphanedReadingLogs,
        orphanedPrayerLogs: orphanedPrayerLogs,
        orphanedKazaLogs: orphanedKazaLogs,
        orphanedReflectionLogs: orphanedReflectionLogs,
        p13SearchMatches: p13SearchMatches,
      );
    });
