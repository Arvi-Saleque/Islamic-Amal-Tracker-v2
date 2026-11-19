import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase6_sync_local_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_conflict_resolver.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/data/sync/dua_user_state_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/sync/kaza_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/sync/prayer_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/reading_sync_mapper.dart';

void main() {
  group('Defect 1: Phase6SyncLocalApplier reflection_logs support', () {
    late AppDatabase database;
    late Phase6SyncLocalApplier applier;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      applier = Phase6SyncLocalApplier(database);
    });

    tearDown(() async {
      await database.close();
    });

    test(
      'markSynced handles reflection_logs without throwing ArgumentError',
      () async {
        const remoteId = 'reflection-log-rem-1';
        final now = DateTime.now().toUtc();

        // Seed a gunah_log
        await database
            .into(database.gunahLogs)
            .insert(
              GunahLogsCompanion.insert(
                id: 'reflection-local-1',
                remoteId: const Value(remoteId),
                trackerItemId: 'default-tracker-item',
                logDate: DateTime.utc(2026, 9, 24),
                syncStatus: const Value(SyncRecordStatuses.pending),
              ),
            );

        // Call markSynced for reflection_logs
        await expectLater(
          applier.markSynced(
            tableName: SyncTableNames.reflectionLogs,
            originalRemoteId: remoteId,
            recordRemoteId: remoteId,
            lastSyncedAt: now,
            serverVersion: 3,
            serverUpdatedAt: now,
          ),
          completes,
        );

        final row = await (database.select(
          database.gunahLogs,
        )..where((r) => r.remoteId.equals(remoteId))).getSingle();

        expect(row.syncStatus, SyncRecordStatuses.synced);
        expect(row.version, 3);
        expect(row.lastSyncedAt, isNotNull);
      },
    );

    test('markConflict handles reflection_logs', () async {
      const remoteId = 'reflection-log-rem-2';

      await database
          .into(database.gunahLogs)
          .insert(
            GunahLogsCompanion.insert(
              id: 'reflection-local-2',
              remoteId: const Value(remoteId),
              trackerItemId: 'default-tracker-item',
              logDate: DateTime.utc(2026, 9, 24),
              syncStatus: const Value(SyncRecordStatuses.pending),
            ),
          );

      await expectLater(
        applier.markConflict(
          tableName: SyncTableNames.reflectionLogs,
          originalRemoteId: remoteId,
          recordRemoteId: remoteId,
        ),
        completes,
      );

      final row = await (database.select(
        database.gunahLogs,
      )..where((r) => r.remoteId.equals(remoteId))).getSingle();

      expect(row.syncStatus, SyncRecordStatuses.conflict);
    });
  });

  group('Defect 2: PrayerSyncMapper null-safety and defaults', () {
    const mapper = PrayerSyncMapper();

    test('handles stripped server payload with null user_id and device_id', () {
      final payload = {
        'remote_id': 'prayer-log-1',
        'local_date': '2026-09-24',
        'prayer_key': 'fajr',
        // user_id and source_device_id stripped by server migration 0057
        'user_id': null,
        'source_device_id': null,
        'version': null,
        'fard_rakat': null,
        'fard_status': null,
      };

      final companion = mapper.payloadToCompanion(payload);

      expect(companion.remoteId.value, 'prayer-log-1');
      expect(companion.userId.value, isNull);
      expect(companion.sourceDeviceId.value, isNull);
      expect(companion.version.value, 1);
      expect(companion.fardRakat.value, 2);
      expect(companion.fardStatus.value, 'not_marked');
      expect(companion.prayerName.value, 'fajr');
    });

    test('handles prayer_date fallback key', () {
      final payload = {
        'id': 'prayer-log-2',
        'prayer_date': '2026-09-24',
        'prayer_name': 'asr',
      };

      final companion = mapper.payloadToCompanion(payload);
      expect(companion.remoteId.value, 'prayer-log-2');
      expect(companion.prayerName.value, 'asr');
    });

    test('throws FormatException if remote_id is missing', () {
      expect(
        () => mapper.payloadToCompanion({'local_date': '2026-09-24'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws FormatException if local_date is missing', () {
      expect(
        () => mapper.payloadToCompanion({'remote_id': 'log-3'}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('Defect 3: KazaSyncMapper null-safety', () {
    const mapper = KazaSyncMapper();

    test(
      'trackerPayloadToCompanion handles null user_id, device_id, and version',
      () {
        final payload = {
          'remote_id': 'kaza-tracker-1',
          'prayer_name': 'fajr',
          'user_id': null,
          'source_device_id': null,
          'version': null,
          'pending_count': null,
          'completed_count': null,
        };

        final companion = mapper.trackerPayloadToCompanion(payload);

        expect(companion.remoteId.value, 'kaza-tracker-1');
        expect(companion.userId.value, isNull);
        expect(companion.sourceDeviceId.value, isNull);
        expect(companion.version.value, 1);
        expect(companion.pendingCount.value, 0);
        expect(companion.completedCount.value, 0);
        expect(companion.prayerName.value, 'fajr');
      },
    );

    test(
      'logPayloadToCompanion handles null user_id, device_id, and version',
      () {
        final payload = {
          'remote_id': 'kaza-log-1',
          'log_date': '2026-09-24',
          'prayer_name': 'fajr',
          'user_id': null,
          'source_device_id': null,
          'version': null,
          'count': null,
        };

        final companion = mapper.logPayloadToCompanion(payload);

        expect(companion.remoteId.value, 'kaza-log-1');
        expect(companion.userId.value, isNull);
        expect(companion.sourceDeviceId.value, isNull);
        expect(companion.version.value, 1);
        expect(companion.count.value, 0);
      },
    );
  });

  group(
    'Defect 4: SyncConflictResolver foreign key fallback to existing.trackerItemId',
    () {
      late AppDatabase database;
      late SyncOutboxDao outboxDao;
      late SyncOutboxWriter outboxWriter;
      late SyncConflictResolver resolver;

      setUp(() {
        database = AppDatabase.forTesting(NativeDatabase.memory());
        outboxDao = SyncOutboxDao(database);
        outboxWriter = SyncOutboxWriter(outboxDao);
        resolver = SyncConflictResolver(
          database: database,
          outboxWriter: outboxWriter,
          reminderRescheduler: () async {},
        );
      });

      tearDown(() async {
        await database.close();
      });

      test(
        'retains existing.trackerItemId when server conflict payload has unmatched tracker item',
        () async {
          const recordRemoteId = '11111111-2222-4333-8444-555555555555';
          const existingTrackerItemId = 'local-item-valid-fk';
          final now = DateTime.now().toUtc();

          // Insert tracker category and item so FK constraint is satisfied
          await database
              .into(database.trackerCategories)
              .insert(
                TrackerCategoriesCompanion.insert(
                  id: 'cat-1',
                  name: 'Category 1',
                  section: 'daily_amal',
                  iconKey: 'star',
                  colorToken: 'emerald',
                  sortOrder: 0,
                ),
              );
          await database
              .into(database.trackerItems)
              .insert(
                TrackerItemsCompanion.insert(
                  id: existingTrackerItemId,
                  categoryId: 'cat-1',
                  title: 'Daily Amal Item',
                  section: 'daily_amal',
                  trackerType: 'binary',
                  iconKey: 'star',
                  colorToken: 'emerald',
                  sortOrder: 0,
                ),
              );

          // Insert existing daily_amal_log with valid FK
          await database
              .into(database.dailyAmalLogs)
              .insert(
                DailyAmalLogsCompanion.insert(
                  id: 'local-amal-log-1',
                  remoteId: const Value(recordRemoteId),
                  trackerItemId: existingTrackerItemId,
                  logDate: DateTime.utc(2026, 9, 24),
                  syncStatus: const Value(SyncRecordStatuses.conflict),
                  version: const Value(1),
                  updatedAt: Value(now.subtract(const Duration(minutes: 5))),
                ),
              );

          // Insert an outbox operation for this record
          await outboxDao.insertOperation(
            tableName: 'daily_amal_logs',
            recordRemoteId: recordRemoteId,
            operationType: SyncOperationTypes.upsert,
            payloadJson: jsonEncode({
              'remote_id': recordRemoteId,
              'local_date': '2026-09-24',
              'tracker_item_id': 'non-existent-remote-id',
              'tracker_item_remote_id': 'non-existent-remote-id',
              'is_completed': false,
            }),
            baseVersion: 1,
          );
          final outboxOperations = await database
              .select(database.syncOutbox)
              .get();
          expect(outboxOperations, hasLength(1));
          final op = outboxOperations.first;

          // Conflict payload from server with an unknown/unmatched tracker item
          final serverConflict = SyncPushConflict(
            operationId: op.operationId,
            tableName: 'daily_amal_logs',
            recordRemoteId: recordRemoteId,
            operationType: SyncOperationType.upsert,
            baseVersion: 1,
            serverVersion: 5,
            serverUpdatedAt: now,
            localPayload: {
              'remote_id': recordRemoteId,
              'local_date': '2026-09-24',
              'tracker_item_id': 'non-existent-remote-id',
              'tracker_item_remote_id': 'non-existent-remote-id',
              'is_completed': false,
            },
            serverPayload: {
              'remote_id': recordRemoteId,
              'local_date': '2026-09-24',
              'tracker_item_id': 'non-existent-remote-id',
              'tracker_item_remote_id': 'non-existent-remote-id',
              'is_completed': true,
              'created_at': now.toIso8601String(),
              'updated_at': now.toIso8601String(),
              'version': 5,
            },
            resolutionHint: 'version_mismatch',
          );

          // Resolving must not throw SQLite foreign key constraint failed
          await expectLater(
            resolver.resolveConflict(serverConflict),
            completes,
          );

          final updatedRow = await (database.select(
            database.dailyAmalLogs,
          )..where((r) => r.remoteId.equals(recordRemoteId))).getSingle();

          expect(updatedRow.trackerItemId, existingTrackerItemId);
          expect(updatedRow.isCompleted, true);
        },
      );
    },
  );

  group('Defect 5: DuaUserStateSyncMapper version and null-safety', () {
    const mapper = DuaUserStateSyncMapper();

    test('handles null, string, and num version without TypeError', () {
      final payloadNullVersion = {
        'remote_id': 'dua-state-1',
        'dua_id': 'dua-101',
        'version': null,
      };
      final comp1 = mapper.payloadToCompanion(payloadNullVersion);
      expect(comp1.version.value, 1);

      final payloadStringVersion = {
        'remote_id': 'dua-state-2',
        'dua_id': 'dua-101',
        'version': '4',
      };
      final comp2 = mapper.payloadToCompanion(payloadStringVersion);
      expect(comp2.version.value, 4);

      final payloadNumVersion = {
        'remote_id': 'dua-state-3',
        'dua_id': 'dua-101',
        'version': 5.0,
      };
      final comp3 = mapper.payloadToCompanion(payloadNumVersion);
      expect(comp3.version.value, 5);
    });

    test('handles string is_favorite and null personal_note/user_id', () {
      final payload = {
        'remote_id': 'dua-state-4',
        'dua_id': 'dua-102',
        'is_favorite': 'true',
        'personal_note': null,
        'user_id': null,
      };

      final companion = mapper.payloadToCompanion(payload);
      expect(companion.isFavorite.value, true);
      expect(companion.personalNote.value, isNull);
      expect(companion.userId.value, isNull);
    });
  });

  group('ReadingSyncMapper type resilience', () {
    const mapper = ReadingSyncMapper();

    test(
      'handles integer target_value and completed_value without double cast crash',
      () {
        final payload = {
          'remote_id': 'reading-log-1',
          'local_date': '2026-09-24',
          'target_value': 10, // integer from json
          'completed_value': 5, // integer from json
          'duration_minutes': 15,
          'version': 2,
        };

        final companion = mapper.payloadToCompanion(
          payload,
          trackerItemLocalId: 'tracker-item-1',
        );

        expect(companion.targetValue.value, 10.0);
        expect(companion.completedValue.value, 5.0);
        expect(companion.durationMinutes.value, 15);
        expect(companion.version.value, 2);
      },
    );
  });
}
