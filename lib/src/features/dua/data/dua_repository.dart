import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/sync/sync_device_id_service.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/sync/sync_outbox_dao.dart';
import '../../../core/sync/sync_outbox_writer.dart';
import '../../../core/sync/sync_repository_transaction.dart';
import '../../../core/sync/sync_write_identity.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import 'sync/dua_user_state_sync_mapper.dart';

final duaRepositoryProvider = Provider<DuaRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final metadataDao = SyncMetadataDao(database);
  return DuaRepository(
    database: database,
    idGenerator: ref.watch(idGeneratorProvider),
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService: SyncDeviceIdService(SyncMetadataDao(database)),
    currentUserIdReader: () =>
        metadataDao.getValue(SyncMetadataKeys.currentUserId),
  );
});

class DuaRepository {
  DuaRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
    SyncOutboxWriter? outboxWriter,
    SyncDeviceIdService? deviceIdService,
    Future<String?> Function()? currentUserIdReader,
  }) : _database = database,
       _idGenerator = idGenerator,
       _outboxWriter =
           outboxWriter ?? SyncOutboxWriter(SyncOutboxDao(database)),
       _deviceIdService =
           deviceIdService ?? SyncDeviceIdService(SyncMetadataDao(database)),
       _currentUserIdReader = currentUserIdReader ?? _noCurrentUserId,
       _requiresAttachedUserForSync = currentUserIdReader != null,
       _syncTransaction = SyncRepositoryTransaction(database);

  final AppDatabase _database;
  final IdGenerator _idGenerator;
  final SyncOutboxWriter _outboxWriter;
  final SyncDeviceIdService _deviceIdService;
  final Future<String?> Function() _currentUserIdReader;
  final bool _requiresAttachedUserForSync;
  final SyncRepositoryTransaction _syncTransaction;
  static const _syncMapper = DuaUserStateSyncMapper();

  Future<SyncWriteIdentity> _syncIdentity() {
    return resolveSyncWriteIdentity(
      currentUserIdReader: _currentUserIdReader,
      requiresAttachedUserForSync: _requiresAttachedUserForSync,
      deviceIdService: _deviceIdService,
    );
  }

  Stream<List<DuaCategory>> watchCategories() {
    final query = _database.select(_database.duaCategories)
      ..orderBy([(category) => OrderingTerm.asc(category.sortOrder)]);

    return query.watch();
  }

  Stream<List<DuaEntry>> watchEntries() {
    final query = _database.select(_database.duaEntries)
      ..orderBy([(entry) => OrderingTerm.asc(entry.sortOrder)]);

    return query.watch();
  }

  Stream<List<DuaUserState>> watchUserStates() {
    final query = _database.select(_database.duaUserStates)
      ..where((state) => state.deletedAt.isNull());

    return query.watch();
  }

  Future<void> setFavorite({
    required String duaId,
    required bool isFavorite,
  }) async {
    await _upsertUserState(duaId: duaId, isFavorite: Value(isFavorite));
  }

  Future<void> setPersonalNote({
    required String duaId,
    required String? personalNote,
  }) async {
    final trimmedNote = personalNote?.trim();

    await _upsertUserState(
      duaId: duaId,
      personalNote: Value(
        trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
      ),
    );
  }

  Future<void> resetUserState({required String duaId}) async {
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getUserState(duaId);
      if (existing == null || existing.deletedAt != null) return;

      final now = DateTime.now().toUtc();
      final deleted = existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        deletedAt: Value(now),
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.duaUserStates)
          .insertOnConflictUpdate(deleted);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueDelete(
          deleted,
          baseVersion: baseVersionForLocalOnlyRow(
            syncStatus: existing.syncStatus,
            version: existing.version,
          ),
        );
      }
    });
  }

  Future<void> _upsertUserState({
    required String duaId,
    Value<bool> isFavorite = const Value.absent(),
    Value<String?> personalNote = const Value.absent(),
  }) async {
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      final existing = await _getUserState(duaId);

      if (existing == null) {
        final id = _idGenerator.newId();
        await _database
            .into(_database.duaUserStates)
            .insert(
              DuaUserStatesCompanion.insert(
                id: id,
                userId: Value(syncIdentity.userId),
                duaId: duaId,
                isFavorite: isFavorite.present
                    ? isFavorite
                    : const Value(false),
                personalNote: personalNote,
                syncStatus: Value(syncIdentity.syncStatus),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
                sourceDeviceId: Value(syncIdentity.deviceId),
              ),
            );
        final inserted = (await _getUserState(duaId))!;
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueUpsert(inserted, baseVersion: 0);
        }
        return;
      }

      final updated = existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        isFavorite: isFavorite.present ? isFavorite.value : existing.isFavorite,
        personalNote: personalNote,
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        deletedAt: const Value(null),
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.duaUserStates)
          .insertOnConflictUpdate(updated);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueUpsert(
          updated,
          baseVersion: baseVersionForLocalOnlyRow(
            syncStatus: existing.syncStatus,
            version: existing.version,
          ),
        );
      }
    });
  }

  Future<DuaUserState?> _getUserState(String duaId) {
    return (_database.select(
      _database.duaUserStates,
    )..where((state) => state.duaId.equals(duaId))).getSingleOrNull();
  }

  Future<void> _enqueueUpsert(DuaUserState state, {required int baseVersion}) {
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.duaUserStates,
      recordRemoteId: state.remoteId,
      payloadJson: _syncMapper.toPayload(state),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueueDelete(DuaUserState state, {required int baseVersion}) {
    return _outboxWriter.enqueueDelete(
      tableName: SyncTableNames.duaUserStates,
      recordRemoteId: state.remoteId,
      payloadJson: _syncMapper.toPayload(state),
      baseVersion: baseVersion,
    );
  }
}

Future<String?> _noCurrentUserId() async => null;
