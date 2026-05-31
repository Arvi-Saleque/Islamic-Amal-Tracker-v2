import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late KazaRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    repository = _buildRepository(database, SyncOutboxWriter(outboxDao));
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> clearOutbox() => database.delete(database.syncOutbox).go();

  test('adds kaza trackers and enqueues upserts', () async {
    await repository.ensureKazaTrackersExist();

    final trackers = await database.select(database.kazaTrackers).get();
    final operations = await outboxDao.getPendingOperations();

    expect(trackers, hasLength(5));
    expect(operations, hasLength(5));
    expect(
      operations.every(
        (operation) =>
            operation.recordTableName == SyncTableNames.kazaTrackers &&
            operation.operationType == SyncOperationTypes.upsert &&
            operation.baseVersion == 0,
      ),
      isTrue,
    );
    expect(trackers.every((tracker) => tracker.sourceDeviceId != null), isTrue);

    final payload =
        jsonDecode(operations.first.payloadJson) as Map<String, dynamic>;
    expect(payload['remote_id'], operations.first.recordRemoteId);
    expect(payload['source_device_id'], isNotNull);
    expect(payload['version'], 1);
    expect(payload['prayer_name'], isNotEmpty);
  });

  test('completes kaza and enqueues upserts for log and tracker', () async {
    await repository.ensureKazaTrackersExist();
    await repository.setPendingCount(
      prayerName: PrayerName.fajr.value,
      count: 2,
    );
    await clearOutbox();

    await repository.incrementKaza(
      prayerName: PrayerName.fajr.value,
      date: DateTime(2026, 5, 16),
    );

    final log = (await database.select(database.kazaLogs).get()).single;
    final tracker = (await database.select(database.kazaTrackers).get())
        .singleWhere((tracker) => tracker.prayerName == PrayerName.fajr.value);
    final operations = await outboxDao.getPendingOperations();
    final logOperation = operations.singleWhere(
      (operation) => operation.recordTableName == SyncTableNames.kazaLogs,
    );
    final trackerOperation = operations.singleWhere(
      (operation) => operation.recordTableName == SyncTableNames.kazaTrackers,
    );
    final logPayload =
        jsonDecode(logOperation.payloadJson) as Map<String, dynamic>;
    final trackerPayload =
        jsonDecode(trackerOperation.payloadJson) as Map<String, dynamic>;

    expect(log.count, 1);
    expect(log.sourceDeviceId, isNotNull);
    expect(log.version, 1);
    expect(tracker.pendingCount, 1);
    expect(tracker.completedCount, 1);
    expect(tracker.version, 3);
    expect(logOperation.operationType, SyncOperationTypes.upsert);
    expect(logOperation.baseVersion, 0);
    expect(logPayload['remote_id'], log.remoteId);
    expect(logPayload['version'], 1);
    expect(trackerOperation.operationType, SyncOperationTypes.upsert);
    expect(trackerOperation.baseVersion, 2);
    expect(trackerPayload['remote_id'], tracker.remoteId);
    expect(trackerPayload['pending_count'], 1);
    expect(trackerPayload['completed_count'], 1);
  });

  test(
    'deletes kaza tracker and log with soft delete outbox operations',
    () async {
      await repository.ensureKazaTrackersExist();
      await repository.setPendingCount(
        prayerName: PrayerName.asr.value,
        count: 1,
      );
      await repository.incrementKaza(
        prayerName: PrayerName.asr.value,
        date: DateTime(2026, 5, 16),
      );
      await clearOutbox();

      await repository.deleteKazaLog(
        prayerName: PrayerName.asr.value,
        date: DateTime(2026, 5, 16),
      );
      await repository.deleteKazaTracker(prayerName: PrayerName.asr.value);

      final log = (await database.select(database.kazaLogs).get()).single;
      final tracker = (await database.select(database.kazaTrackers).get())
          .singleWhere((tracker) => tracker.prayerName == PrayerName.asr.value);
      final operations = await outboxDao.getPendingOperations();

      expect(log.deletedAt, isNotNull);
      expect(tracker.deletedAt, isNotNull);
      expect(
        operations.map((operation) => operation.recordTableName),
        containsAll([SyncTableNames.kazaLogs, SyncTableNames.kazaTrackers]),
      );
      expect(
        operations.every(
          (operation) => operation.operationType == SyncOperationTypes.delete,
        ),
        isTrue,
      );
    },
  );

  test('rolls back log and tracker when second outbox enqueue fails', () async {
    await repository.ensureKazaTrackersExist();
    await repository.setPendingCount(
      prayerName: PrayerName.maghrib.value,
      count: 2,
    );
    await clearOutbox();
    final failingRepository = _buildRepository(
      database,
      _ThrowOnTrackerUpsertOutboxWriter(outboxDao),
    );

    await expectLater(
      failingRepository.incrementKaza(
        prayerName: PrayerName.maghrib.value,
        date: DateTime(2026, 5, 16),
      ),
      throwsStateError,
    );

    final tracker = (await database.select(database.kazaTrackers).get())
        .singleWhere(
          (tracker) => tracker.prayerName == PrayerName.maghrib.value,
        );

    expect(await database.select(database.kazaLogs).get(), isEmpty);
    expect(tracker.pendingCount, 2);
    expect(tracker.completedCount, 0);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });
}

KazaRepository _buildRepository(
  AppDatabase database,
  SyncOutboxWriter outboxWriter,
) {
  return KazaRepository(
    database: database,
    idGenerator: IdGenerator(),
    outboxWriter: outboxWriter,
    deviceIdService: SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    ),
  );
}

class _ThrowOnTrackerUpsertOutboxWriter extends SyncOutboxWriter {
  const _ThrowOnTrackerUpsertOutboxWriter(super.outboxDao);

  @override
  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) async {
    if (tableName == SyncTableNames.kazaTrackers) {
      throw StateError('forced kaza tracker outbox failure');
    }

    return super.enqueueUpsert(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
      payloadJson: payloadJson,
      baseVersion: baseVersion,
    );
  }
}
