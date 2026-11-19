import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_conflict_resolver.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_local_delta.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/kaza_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/sync/prayer_sync_mapper.dart';

import '../../helpers/prayer_repository_test_factory.dart';

const _serverPrayerId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _serverSettingId = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
const _localSettingId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
const _trackerId = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  group('Y1: device placeholders take the other phone\'s data', () {
    test('a local_only prayer row is replaced by the pulled one', () async {
      final date = DateTime(2026, 10, 20);
      await buildTestPrayerRepository(
        database: database,
      ).ensurePrayerLogsForDate(date);
      final placeholder = (await database.select(database.prayerLogs).get())
          .singleWhere((log) => log.prayerName == PrayerName.fajr.value);
      expect(placeholder.syncStatus, SyncRecordStatuses.localOnly);

      final payload = const PrayerSyncMapper().toPayload(placeholder)
        ..['remote_id'] = _serverPrayerId
        ..['fard_status'] = FardStatus.prayed.value
        ..['version'] = 4;
      await Phase7SyncRemoteApplier(database).applyChanges([
        SyncPullChange(
          tableName: SyncTableNames.prayerLogs,
          remoteId: _serverPrayerId,
          operation: SyncOperationType.upsert,
          serverVersion: 4,
          version: 4,
          deletedAt: null,
          payload: payload,
        ),
      ], lastSyncedAt: DateTime.utc(2026, 10, 20, 9));

      final fajr = (await database.select(database.prayerLogs).get())
          .where((log) => log.prayerName == PrayerName.fajr.value)
          .toList();
      expect(fajr, hasLength(1));
      expect(fajr.single.remoteId, _serverPrayerId);
      expect(fajr.single.fardStatus, FardStatus.prayed.value);
      expect(fajr.single.syncStatus, SyncRecordStatuses.synced);
      expect(fajr.single.version, 4);
    });
  });

  group('Y4: a setting made on two phones', () {
    test(
      'the unpushed local copy takes the server id and pushes its value',
      () async {
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: 'dhikr_interval.durood',
                value: '{"enabled":true}',
              ).copyWith(
                remoteId: const Value(_localSettingId),
                syncStatus: const Value(SyncRecordStatuses.pending),
                version: const Value(1),
              ),
            );
        await outboxDao.insertOperation(
          tableName: SyncTableNames.appSettings,
          recordRemoteId: _localSettingId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'key': 'dhikr_interval.durood',
            'remote_id': _localSettingId,
            'value': '{"enabled":true}',
          }),
          baseVersion: 0,
          status: SyncOutboxStatuses.failed,
        );

        await Phase7SyncRemoteApplier(database).applyChanges([
          SyncPullChange(
            tableName: SyncTableNames.appSettings,
            remoteId: _serverSettingId,
            operation: SyncOperationType.upsert,
            serverVersion: 3,
            version: 3,
            deletedAt: null,
            payload: {
              'remote_id': _serverSettingId,
              'key': 'dhikr_interval.durood',
              'value': '{"enabled":false}',
              'created_at': '2026-10-20T08:00:00.000Z',
              'updated_at': '2026-10-20T08:00:00.000Z',
              'version': 3,
            },
          ),
        ], lastSyncedAt: DateTime.utc(2026, 10, 20, 9));

        final setting = (await database.select(database.appSettings).get())
            .singleWhere((row) => row.key == 'dhikr_interval.durood');
        expect(setting.remoteId, _serverSettingId);
        expect(setting.value, '{"enabled":true}');
        expect(setting.version, 3);
        expect(setting.syncStatus, SyncRecordStatuses.pending);

        final operations = await database.select(database.syncOutbox).get();
        expect(operations, hasLength(1));
        final op = operations.single;
        expect(op.recordRemoteId, _serverSettingId);
        expect(op.status, SyncOutboxStatuses.pending);
        expect(op.baseVersion, 3);
        final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;
        expect(payload['remote_id'], _serverSettingId);
        expect(payload['value'], '{"enabled":true}');
      },
    );
  });

  group('Y5: later edits keep their order after a push', () {
    test('rebasedBaseVersion moves the chain onto the server version', () {
      // Op 1 (base 5) accepted at 6; ops 2 and 3 were based on 6 and 7.
      expect(
        rebasedBaseVersion(
          operationBaseVersion: 6,
          acceptedBaseVersion: 5,
          serverVersion: 6,
        ),
        6,
      );
      expect(
        rebasedBaseVersion(
          operationBaseVersion: 7,
          acceptedBaseVersion: 5,
          serverVersion: 6,
        ),
        7,
      );
      // Local and server versions apart: only the distance counts.
      expect(
        rebasedBaseVersion(
          operationBaseVersion: 12,
          acceptedBaseVersion: 10,
          serverVersion: 3,
        ),
        4,
      );
      expect(
        rebasedBaseVersion(
          operationBaseVersion: null,
          acceptedBaseVersion: 5,
          serverVersion: 6,
        ),
        6,
      );
    });

    test('the dao rebases each pending operation on its own', () async {
      for (final base in [6, 7]) {
        await outboxDao.insertOperation(
          tableName: SyncTableNames.appSettings,
          recordRemoteId: _serverSettingId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({'key': 'k', 'value': '$base'}),
          baseVersion: base,
        );
      }

      await outboxDao.rebasePendingOperationsAfterAccepted(
        tableName: SyncTableNames.appSettings,
        recordRemoteId: _serverSettingId,
        acceptedBaseVersion: 5,
        serverVersion: 20,
      );

      final bases = (await outboxDao.getPendingOperations())
          .map((op) => op.baseVersion)
          .toList();
      expect(bases, [20, 21]);
    });
  });

  group('Y6: kaza counts from two phones add up', () {
    late SyncConflictResolver resolver;

    setUp(() {
      resolver = SyncConflictResolver(
        database: database,
        outboxWriter: SyncOutboxWriter(outboxDao),
      );
    });

    Future<void> insertTracker({required int pending, required int done}) {
      return database
          .into(database.kazaTrackers)
          .insert(
            KazaTrackersCompanion.insert(
              id: 'tracker-fajr',
              prayerName: PrayerName.fajr.value,
            ).copyWith(
              remoteId: const Value(_trackerId),
              pendingCount: Value(pending),
              completedCount: Value(done),
              syncStatus: const Value(SyncRecordStatuses.conflict),
              version: const Value(6),
            ),
          );
    }

    Future<String> insertOp(
      Map<String, Object?> delta, {
      required int pending,
      required int done,
      required int base,
    }) async {
      await outboxDao.insertOperation(
        tableName: SyncTableNames.kazaTrackers,
        recordRemoteId: _trackerId,
        operationType: SyncOperationTypes.upsert,
        payloadJson: jsonEncode(
          SyncLocalDelta.attach({
            'remote_id': _trackerId,
            'prayer_name': PrayerName.fajr.value,
            'pending_count': pending,
            'completed_count': done,
          }, delta),
        ),
        baseVersion: base,
      );
      return (await database.select(database.syncOutbox).get())
          .last
          .operationId;
    }

    SyncPushConflict conflictFor(String operationId) => SyncPushConflict(
      operationId: operationId,
      tableName: SyncTableNames.kazaTrackers,
      recordRemoteId: _trackerId,
      operationType: SyncOperationType.upsert,
      baseVersion: 5,
      serverVersion: 6,
      serverUpdatedAt: DateTime.utc(2026, 10, 20, 10),
      localPayload: const {},
      // The other phone also completed one: 10/0 became 9/1 there.
      serverPayload: {
        'remote_id': _trackerId,
        'prayer_name': PrayerName.fajr.value,
        'pending_count': 9,
        'completed_count': 1,
        'created_at': '2026-10-01T00:00:00.000Z',
        'updated_at': '2026-10-20T10:00:00.000Z',
        'version': 6,
      },
      resolutionHint: 'version_mismatch',
    );

    test('one completion on each phone gives two', () async {
      await insertTracker(pending: 9, done: 1);
      final opId = await insertOp(
        {'pending_count': -1, 'completed_count': 1},
        pending: 9,
        done: 1,
        base: 5,
      );

      await resolver.resolveConflict(conflictFor(opId));

      final tracker = await database.select(database.kazaTrackers).getSingle();
      expect(tracker.pendingCount, 8);
      expect(tracker.completedCount, 2);
      expect(tracker.syncStatus, SyncRecordStatuses.pending);

      final op = await database.select(database.syncOutbox).getSingle();
      expect(op.status, SyncOutboxStatuses.pending);
      expect(op.baseVersion, 6);
      final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;
      expect(payload['pending_count'], 8);
      expect(payload['completed_count'], 2);
      // Kept, so a further conflict adds the same change again.
      expect(SyncLocalDelta.read(op.payloadJson), {
        'pending_count': -1,
        'completed_count': 1,
      });
    });

    test('later edits of the row are folded into the retry', () async {
      await insertTracker(pending: 8, done: 2);
      final first = await insertOp(
        {'pending_count': -1, 'completed_count': 1},
        pending: 9,
        done: 1,
        base: 5,
      );
      await insertOp(
        {'pending_count': -1, 'completed_count': 1},
        pending: 8,
        done: 2,
        base: 6,
      );

      await resolver.resolveConflict(conflictFor(first));

      final tracker = await database.select(database.kazaTrackers).getSingle();
      expect(tracker.pendingCount, 7);
      expect(tracker.completedCount, 3);
      final op = await database.select(database.syncOutbox).getSingle();
      expect(op.operationId, first);
      expect(jsonDecode(op.payloadJson)['completed_count'], 3);
    });

    test(
      'an operation without a recorded change keeps the server values',
      () async {
        await insertTracker(pending: 12, done: 0);
        await outboxDao.insertOperation(
          tableName: SyncTableNames.kazaTrackers,
          recordRemoteId: _trackerId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'remote_id': _trackerId,
            'prayer_name': PrayerName.fajr.value,
            'pending_count': 12,
            'completed_count': 0,
          }),
          baseVersion: 5,
        );
        final opId = (await database.select(database.syncOutbox).getSingle())
            .operationId;

        await resolver.resolveConflict(conflictFor(opId));

        final tracker = await database
            .select(database.kazaTrackers)
            .getSingle();
        expect(tracker.pendingCount, 9);
        expect(tracker.completedCount, 1);
      },
    );

    test('the change is never sent to the server', () {
      final op = PendingSyncOperation(
        operationId: '11111111-1111-4111-8111-111111111111',
        tableName: SyncTableNames.kazaTrackers,
        recordRemoteId: _trackerId,
        operationType: SyncOperationType.upsert,
        baseVersion: 5,
        payloadJson: jsonEncode(
          SyncLocalDelta.attach({'pending_count': 3}, {'pending_count': -1}),
        ),
        createdAt: DateTime.utc(2026, 10, 20),
      );
      final json = op.toJson();
      expect(json['payloadJson'], isNot(contains(SyncLocalDelta.payloadKey)));
      expect(json['payload'], {'pending_count': 3});
    });

    test('completing a kaza records the change with the operation', () async {
      final repository = KazaRepository(
        database: database,
        idGenerator: IdGenerator(),
        outboxWriter: SyncOutboxWriter(outboxDao),
        deviceIdService: SyncDeviceIdService(
          SyncMetadataDao(database),
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
      );
      await repository.ensureKazaTrackersExist();
      await repository.setPendingCount(
        prayerName: PrayerName.fajr.value,
        count: 2,
      );
      await database.delete(database.syncOutbox).go();

      await repository.incrementKaza(
        prayerName: PrayerName.fajr.value,
        date: DateTime(2026, 10, 20),
      );

      final operations = await outboxDao.getPendingOperations();
      final trackerOp = operations.singleWhere(
        (op) => op.recordTableName == SyncTableNames.kazaTrackers,
      );
      final logOp = operations.singleWhere(
        (op) => op.recordTableName == SyncTableNames.kazaLogs,
      );
      expect(SyncLocalDelta.read(trackerOp.payloadJson), {
        'pending_count': -1,
        'completed_count': 1,
      });
      expect(SyncLocalDelta.read(logOp.payloadJson), {'count': 1});
    });
  });
}
