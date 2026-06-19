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
import 'package:islamic_amal_tracker_v2/src/features/dua/data/dua_repository.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late DuaRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    repository = _buildRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> clearOutbox() => database.delete(database.syncOutbox).go();

  test('watches seeded dua categories and entries', () async {
    final categories = await repository.watchCategories().first;
    final entries = await repository.watchEntries().first;

    expect(
      categories.map((category) => category.nameEn),
      contains('Quranic Duas'),
    );
    expect(
      entries.map((entry) => entry.sourceReference),
      contains('Quran 2:201'),
    );
  });

  test('saves favorite and personal note state for a dua', () async {
    const duaId = 'dua_rabbi_zidni_ilma';

    await repository.setFavorite(duaId: duaId, isFavorite: true);
    await repository.setPersonalNote(
      duaId: duaId,
      personalNote: 'Read before study.',
    );

    final states = await repository.watchUserStates().first;
    final state = states.singleWhere((state) => state.duaId == duaId);

    expect(state.isFavorite, isTrue);
    expect(state.personalNote, 'Read before study.');
    expect(state.syncStatus, SyncStatus.pending.value);
  });

  test('favorite and unfavorite dua enqueue dua_user_states upserts', () async {
    const duaId = 'dua_rabbi_zidni_ilma';

    await repository.setFavorite(duaId: duaId, isFavorite: true);
    final created = (await repository.watchUserStates().first).singleWhere(
      (state) => state.duaId == duaId,
    );
    await clearOutbox();

    await repository.setFavorite(duaId: duaId, isFavorite: false);

    final updated = (await repository.watchUserStates().first).singleWhere(
      (state) => state.duaId == duaId,
    );
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(updated.id, created.id);
    expect(updated.remoteId, created.remoteId);
    expect(updated.isFavorite, isFalse);
    expect(updated.syncStatus, SyncRecordStatuses.pending);
    expect(updated.sourceDeviceId, isNotNull);
    expect(updated.version, 2);
    expect(operation.recordTableName, SyncTableNames.duaUserStates);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.recordRemoteId, created.remoteId);
    expect(operation.baseVersion, 1);
    expect(payload['dua_id'], duaId);
    expect(payload['is_favorite'], isFalse);
    expect(payload['version'], 2);
  });

  test('custom note update enqueues dua_user_states upsert', () async {
    const duaId = 'dua_la_ilaha_illa_anta';

    await repository.setPersonalNote(
      duaId: duaId,
      personalNote: 'Keep for hardship.',
    );

    final state = (await repository.watchUserStates().first).singleWhere(
      (state) => state.duaId == duaId,
    );
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(state.personalNote, 'Keep for hardship.');
    expect(state.version, 1);
    expect(operation.recordTableName, SyncTableNames.duaUserStates);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.baseVersion, 0);
    expect(payload['personal_note'], 'Keep for hardship.');
    expect(payload['remote_id'], state.remoteId);
  });

  test('reset user state soft-deletes and enqueues delete', () async {
    const duaId = 'dua_rabbi_zidni_ilma';

    await repository.setFavorite(duaId: duaId, isFavorite: true);
    final created = (await repository.watchUserStates().first).singleWhere(
      (state) => state.duaId == duaId,
    );
    await clearOutbox();

    await repository.resetUserState(duaId: duaId);

    final allRows = await database.select(database.duaUserStates).get();
    final deleted = allRows.singleWhere((state) => state.duaId == duaId);
    final activeStates = await repository.watchUserStates().first;
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(activeStates.where((state) => state.duaId == duaId), isEmpty);
    expect(deleted.id, created.id);
    expect(deleted.deletedAt, isNotNull);
    expect(deleted.syncStatus, SyncRecordStatuses.pending);
    expect(deleted.version, 2);
    expect(operation.recordTableName, SyncTableNames.duaUserStates);
    expect(operation.operationType, SyncOperationTypes.delete);
    expect(operation.recordRemoteId, created.remoteId);
    expect(operation.baseVersion, 1);
    expect(payload['deleted_at'], isNotNull);
  });

  test('rolls back dua state when outbox enqueue throws', () async {
    final failingRepository = _buildRepository(
      database: database,
      outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
    );

    await expectLater(
      failingRepository.setFavorite(
        duaId: 'dua_rabbi_zidni_ilma',
        isFavorite: true,
      ),
      throwsStateError,
    );

    expect(await database.select(database.duaUserStates).get(), isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test('clears blank personal note without removing favorite state', () async {
    const duaId = 'dua_la_ilaha_illa_anta';

    await repository.setFavorite(duaId: duaId, isFavorite: true);
    await repository.setPersonalNote(duaId: duaId, personalNote: '  ');

    final state = (await repository.watchUserStates().first).single;

    expect(state.isFavorite, isTrue);
    expect(state.personalNote, isNull);
  });
}

DuaRepository _buildRepository({
  required AppDatabase database,
  required SyncOutboxWriter outboxWriter,
}) {
  return DuaRepository(
    database: database,
    idGenerator: IdGenerator(),
    outboxWriter: outboxWriter,
    deviceIdService: SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    ),
  );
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

  @override
  Future<void> enqueueDelete({
    required String tableName,
    required String recordRemoteId,
    required int baseVersion,
    Map<String, dynamic>? payloadJson,
  }) async {
    throw StateError('forced outbox failure');
  }
}
