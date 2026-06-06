import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late TrackerRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    repository = buildTestTrackerRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> clearOutbox() => database.delete(database.syncOutbox).go();

  Future<String> createReflectionItem() async {
    final category = (await repository.getCategories(
      TrackerSection.gunah,
    )).first;

    return repository.createTrackerItem(
      section: TrackerSection.gunah,
      categoryId: category.id,
      title: 'Reflection check',
      trackerType: TrackerType.reflection,
      iconKey: 'lock',
      colorToken: 'reflection',
    );
  }

  test('creates reflection log and enqueues upsert', () async {
    final itemId = await createReflectionItem();
    await clearOutbox();

    await repository.setGunahReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      status: GunahStatus.resisted,
      resistanceCount: 1,
      note: '[private-note-redacted]',
    );

    final log = (await database.select(database.gunahLogs).get()).single;
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(log.syncStatus, SyncRecordStatuses.pending);
    expect(log.sourceDeviceId, isNotNull);
    expect(log.version, 1);
    expect(log.remoteId, isNotEmpty);
    expect(operation.recordTableName, SyncTableNames.reflectionLogs);
    expect(operation.recordRemoteId, log.remoteId);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.baseVersion, 0);
    expect(payload['remote_id'], log.remoteId);
    expect(payload['version'], 1);
    expect(payload['local_date'], '2026-05-16');
    expect(payload['content'], '[private-note-redacted]');
    expect(
      payload['metadata_json'],
      isA<Map<String, dynamic>>().having(
        (value) => value['status'],
        'status',
        GunahStatus.resisted.value,
      ),
    );
  });

  test('updates reflection log and enqueues upsert', () async {
    final itemId = await createReflectionItem();
    await clearOutbox();

    await repository.setGunahReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      status: GunahStatus.needsReflection,
      resistanceCount: -2,
      note: '[private-note-redacted]',
    );
    await repository.setGunahReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      status: GunahStatus.cleanDay,
      resistanceCount: 2,
      note: '[private-note-redacted]',
    );

    final log = (await database.select(database.gunahLogs).get()).single;
    final operations = await outboxDao.getPendingOperations();
    final payload =
        jsonDecode(operations.last.payloadJson) as Map<String, dynamic>;

    expect(log.status, GunahStatus.cleanDay.value);
    expect(log.resistanceCount, 2);
    expect(log.completedAt, isNotNull);
    expect(log.version, 2);
    expect(operations.last.recordTableName, SyncTableNames.reflectionLogs);
    expect(operations.last.operationType, SyncOperationTypes.upsert);
    expect(operations.last.baseVersion, 1);
    expect(payload['remote_id'], log.remoteId);
    expect(payload['version'], 2);
    expect(
      (payload['metadata_json'] as Map<String, dynamic>)['status'],
      GunahStatus.cleanDay.value,
    );
  });

  test('deletes reflection log with soft delete and delete outbox', () async {
    final itemId = await createReflectionItem();
    await clearOutbox();
    await repository.setGunahReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      status: GunahStatus.resisted,
      note: '[private-note-redacted]',
    );
    await clearOutbox();

    await repository.deleteGunahReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
    );

    final log = (await database.select(database.gunahLogs).get()).single;
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(log.deletedAt, isNotNull);
    expect(log.syncStatus, SyncRecordStatuses.pending);
    expect(log.version, 2);
    expect(operation.recordTableName, SyncTableNames.reflectionLogs);
    expect(operation.operationType, SyncOperationTypes.delete);
    expect(operation.baseVersion, 1);
    expect(payload['deleted_at'], isNotNull);
    expect(payload['version'], 2);
  });

  test('rolls back reflection create when outbox enqueue fails', () async {
    final itemId = await createReflectionItem();
    await clearOutbox();
    final failingRepository = buildTestTrackerRepository(
      database: database,
      outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
    );

    await expectLater(
      failingRepository.setGunahReflection(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        status: GunahStatus.repented,
        note: '[private-note-redacted]',
      ),
      throwsStateError,
    );

    expect(await database.select(database.gunahLogs).get(), isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('reflection diagnostics do not print private note payloads', () {
    final violations = <String>[];
    final loggingCall = RegExp(
      r'\b(?:debugPrint|print|developer\.log|log)\s*\(',
    );
    final privateContentToken = RegExp(
      r'\b(?:note|payloadJson|reflection_logs|gunahLogs)\b',
    );

    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart'))) {
      final lines = file.readAsLinesSync();
      for (var index = 0; index < lines.length; index += 1) {
        final line = lines[index];
        if (loggingCall.hasMatch(line) && privateContentToken.hasMatch(line)) {
          violations.add('${file.path}:${index + 1}: ${line.trim()}');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Reflection/gunah note or payload content must not be emitted through debug logging.',
    );
  });
}

class _ThrowingSyncOutboxWriter extends SyncOutboxWriter {
  const _ThrowingSyncOutboxWriter(super.outboxDao);

  @override
  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) async {
    throw StateError('forced outbox failure');
  }
}
