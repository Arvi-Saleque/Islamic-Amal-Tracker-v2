import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/reflection_sync_mapper.dart';
import 'package:uuid/uuid.dart';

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

  test(
    'creates daily reflection log with new fields and enqueues upsert',
    () async {
      final itemId = await createReflectionItem();
      await clearOutbox();

      await repository.setGunahReflection(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        status: GunahStatus.cleanDay,
        reflectionType: 'daily_reflection',
        mood: 'peaceful',
        shortNote: 'A beautiful peaceful day',
        tomorrowIntention: 'Wake up early for Fajr',
      );

      final log = (await database.select(database.gunahLogs).get()).single;
      final operation = (await outboxDao.getPendingOperations()).single;
      final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

      expect(log.reflectionType, 'daily_reflection');
      expect(log.mood, 'peaceful');
      expect(log.shortNote, 'A beautiful peaceful day');
      expect(log.tomorrowIntention, 'Wake up early for Fajr');

      // Check sync mapping payload
      expect(payload['metadata_json']['reflection_type'], 'daily_reflection');
      expect(payload['metadata_json']['mood'], 'peaceful');
      expect(
        payload['metadata_json']['short_note'],
        'A beautiful peaceful day',
      );
      expect(
        payload['metadata_json']['tomorrow_intention'],
        'Wake up early for Fajr',
      );
    },
  );

  test(
    'creates self correction log with new fields and enqueues upsert',
    () async {
      final itemId = await createReflectionItem();
      await clearOutbox();

      await repository.setGunahReflection(
        trackerItemId: itemId,
        date: DateTime(2026, 5, 16),
        status: GunahStatus.needsReflection,
        reflectionType: 'self_correction',
        mistakeType: 'anger',
        mistakeText: 'Got angry during work',
        correctionActionType: 'istighfar',
        correctionActionText: 'Recited Istighfar 100 times',
        correctionStatus: 'planned',
        correctionTarget: 100,
        correctionCompletedCount: 20,
        correctionCompletedAt: DateTime(2026, 5, 16, 15, 30),
        triggerReason: 'High workload and stress',
        preventionPlan: 'Take short breaks to calm down',
        extraPrivateNote: 'A private note about anger',
      );

      final log = (await database.select(database.gunahLogs).get()).single;
      final operation = (await outboxDao.getPendingOperations()).single;
      final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

      expect(log.reflectionType, 'self_correction');
      expect(log.mistakeType, 'anger');
      expect(log.mistakeText, 'Got angry during work');
      expect(log.correctionActionType, 'istighfar');
      expect(log.correctionActionText, 'Recited Istighfar 100 times');
      expect(log.correctionStatus, 'planned');
      expect(log.correctionTarget, 100);
      expect(log.correctionCompletedCount, 20);
      expect(log.correctionCompletedAt, DateTime(2026, 5, 16, 15, 30));
      expect(log.triggerReason, 'High workload and stress');
      expect(log.preventionPlan, 'Take short breaks to calm down');
      expect(log.extraPrivateNote, 'A private note about anger');

      // Check sync payload
      expect(payload['metadata_json']['reflection_type'], 'self_correction');
      expect(payload['metadata_json']['mistake_type'], 'anger');
      expect(payload['metadata_json']['mistake_text'], 'Got angry during work');
      expect(payload['metadata_json']['correction_action_type'], 'istighfar');
      expect(payload['metadata_json']['correction_status'], 'planned');
      expect(payload['metadata_json']['correction_target'], 100);
      expect(payload['metadata_json']['correction_completed_count'], 20);
      expect(
        payload['metadata_json']['trigger_reason'],
        'High workload and stress',
      );
    },
  );

  test(
    'old reflection rows default to daily_reflection and are readable',
    () async {
      final itemId = await createReflectionItem();
      await clearOutbox();

      // Insert directly using companion to simulate an old record (or a record created without new columns)
      final logId = 'old_log_id';
      final now = DateTime.now().toUtc();
      await database
          .into(database.gunahLogs)
          .insert(
            GunahLogsCompanion.insert(
              id: logId,
              trackerItemId: itemId,
              logDate: DateTime(2026, 5, 16),
              status: const Value('needs_reflection'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      // Read the log and check defaults
      final log = (await database.select(database.gunahLogs).get()).single;
      expect(log.reflectionType, 'daily_reflection');
      expect(log.mood, isNull);
      expect(log.mistakeType, isNull);
    },
  );

  test('saveDailyReflection creates/updates correct type', () async {
    final itemId = await createReflectionItem();
    await clearOutbox();

    await repository.saveDailyReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      mood: 'spiritual_high',
      shortNote: 'Great connection today',
      tomorrowIntention: 'Maintain concentration',
    );

    final log = (await database.select(database.gunahLogs).get()).single;
    expect(log.reflectionType, 'daily_reflection');
    expect(log.mood, 'spiritual_high');
    expect(log.shortNote, 'Great connection today');
    expect(log.tomorrowIntention, 'Maintain concentration');

    // Update daily reflection
    await repository.saveDailyReflection(
      trackerItemId: itemId,
      date: DateTime(2026, 5, 16),
      mood: 'spiritual_moderate',
      shortNote: 'Slightly distracted',
      tomorrowIntention: 'Improve concentration',
    );

    final updatedLog = (await database.select(database.gunahLogs).get()).single;
    expect(updatedLog.reflectionType, 'daily_reflection');
    expect(updatedLog.mood, 'spiritual_moderate');
    expect(updatedLog.shortNote, 'Slightly distracted');
    expect(updatedLog.tomorrowIntention, 'Improve concentration');
  });

  test('addSelfCorrection creates correct type and fields', () async {
    final itemId = await createReflectionItem();
    await clearOutbox();

    await repository.addSelfCorrection(
      trackerItemId: itemId,
      mistakeText: 'Missed morning routine',
      mistakeType: 'bad_habit',
      correctionActionType: 'nafl_salah',
      correctionActionText: 'Prayed 2 rakat nafl',
      correctionStatus: 'planned',
    );

    final log = (await database.select(database.gunahLogs).get()).single;
    expect(log.reflectionType, 'self_correction');
    expect(log.mistakeText, 'Missed morning routine');
    expect(log.mistakeType, 'bad_habit');
    expect(log.correctionActionType, 'nafl_salah');
    expect(log.correctionActionText, 'Prayed 2 rakat nafl');
    expect(log.correctionStatus, 'planned');
    expect(log.correctionCompletedAt, isNull);
  });

  test('markSelfCorrectionDone updates status and completed date', () async {
    final itemId = await createReflectionItem();
    await clearOutbox();

    await repository.addSelfCorrection(
      trackerItemId: itemId,
      mistakeText: 'Missed morning routine',
      correctionStatus: 'planned',
    );

    final log = (await database.select(database.gunahLogs).get()).single;
    expect(log.correctionStatus, 'planned');
    expect(log.correctionCompletedAt, isNull);

    await repository.markSelfCorrectionDone(log.id);

    final updatedLog = (await database.select(database.gunahLogs).get()).single;
    expect(updatedLog.correctionStatus, 'done');
    expect(updatedLog.correctionCompletedAt, isNotNull);
  });

  test('pending list only returns planned self-corrections', () async {
    final itemId = await createReflectionItem();
    await clearOutbox();

    // 1. Planned self correction
    await repository.addSelfCorrection(
      trackerItemId: itemId,
      mistakeText: 'Planned mistake',
      correctionStatus: 'planned',
    );

    // 2. Done self correction
    await repository.addSelfCorrection(
      trackerItemId: itemId,
      mistakeText: 'Done mistake',
      correctionStatus: 'done',
      date: DateTime.now().subtract(const Duration(days: 1)),
    );

    // 3. Daily reflection (should not show up in pending self corrections)
    await repository.saveDailyReflection(
      trackerItemId: itemId,
      date: DateTime.now().subtract(const Duration(days: 2)),
      mood: 'peaceful',
      shortNote: 'Ref',
      tomorrowIntention: 'Int',
    );

    final pending = await repository.watchPendingSelfCorrections().first;
    expect(pending, hasLength(1));
    expect(pending.first.mistakeText, 'Planned mistake');
    expect(pending.first.correctionStatus, 'planned');
  });

  test(
    'existing daily reflection list does not accidentally show self-correction entries unless intended',
    () async {
      final itemId = await createReflectionItem();
      final otherItemId = await createReflectionItem();
      await clearOutbox();

      final testDate = DateTime(2026, 5, 16);

      // 1. Save daily reflection on testDate
      await repository.saveDailyReflection(
        trackerItemId: itemId,
        date: testDate,
        mood: 'peaceful',
        shortNote: 'Ref',
        tomorrowIntention: 'Int',
      );

      // 2. Add self correction on testDate using a different tracker item
      await repository.addSelfCorrection(
        trackerItemId: otherItemId,
        mistakeText: 'Self correction',
        date: testDate,
      );

      // Watch logs for testDate (simulating existing daily reflection list)
      final logs = await repository.watchGunahLogsForDate(testDate).first;
      expect(logs, hasLength(1));
      expect(logs.first.reflectionType, 'daily_reflection');
      expect(logs.first.mood, 'peaceful');
    },
  );

  test('pulls self_correction row and inserts/reads correctly', () async {
    final itemId = await createReflectionItem();
    final remoteId = const Uuid().v4();
    final now = DateTime.now().toUtc();

    final payload = {
      'remote_id': remoteId,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
      'version': 1,
      'local_date': '2026-05-16',
      'content': 'angry',
      'is_private': true,
      'metadata_json': {
        'tracker_item_local_id': itemId,
        'reflection_type': 'self_correction',
        'mistake_type': 'anger',
        'mistake_text': 'Got angry',
        'correction_action_type': 'istighfar',
        'correction_action_text': 'Recited Istighfar',
        'correction_status': 'planned',
      },
    };

    final companion = const ReflectionSyncMapper().payloadToCompanion(
      payload,
      trackerItemLocalId: itemId,
    );

    await database.into(database.gunahLogs).insert(companion);

    final log = (await database.select(database.gunahLogs).get()).single;
    expect(log.id, remoteId);
    expect(log.reflectionType, 'self_correction');
    expect(log.mistakeType, 'anger');
    expect(log.mistakeText, 'Got angry');
    expect(log.correctionActionType, 'istighfar');
    expect(log.correctionActionText, 'Recited Istighfar');
    expect(log.correctionStatus, 'planned');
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
