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
import 'sync/reminder_sync_mapper.dart';

final reminderCategoryRepositoryProvider = Provider<ReminderCategoryRepository>(
  (ref) {
    final database = ref.watch(appDatabaseProvider);
    final metadataDao = SyncMetadataDao(database);
    return ReminderCategoryRepository(
      database: database,
      idGenerator: ref.watch(idGeneratorProvider),
      outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
      deviceIdService: SyncDeviceIdService(SyncMetadataDao(database)),
      currentUserIdReader: () =>
          metadataDao.getValue(SyncMetadataKeys.currentUserId),
    );
  },
);

class ReminderCategoryRepository {
  ReminderCategoryRepository({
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
  static const _syncMapper = ReminderSyncMapper();

  Future<ReminderCategory?> _getReminderCategory(String id) {
    return (_database.select(
      _database.reminderCategories,
    )..where((category) => category.id.equals(id))).getSingleOrNull();
  }

  Future<SyncWriteIdentity> _syncIdentity({
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) {
    return resolveSyncWriteIdentity(
      currentUserIdReader: _currentUserIdReader,
      requiresAttachedUserForSync: _requiresAttachedUserForSync,
      deviceIdService: _deviceIdService,
      intent: intent,
    );
  }

  Future<void> _enqueueCategoryUpsert(
    ReminderCategory category, {
    required int baseVersion,
  }) {
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.reminderCategories,
      recordRemoteId: category.remoteId,
      payloadJson: _syncMapper.categoryToPayload(category),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueueCategoryDelete(
    ReminderCategory category, {
    required int baseVersion,
  }) {
    return _outboxWriter.enqueueDelete(
      tableName: SyncTableNames.reminderCategories,
      recordRemoteId: category.remoteId,
      payloadJson: _syncMapper.categoryToPayload(category),
      baseVersion: baseVersion,
    );
  }

  Stream<List<ReminderCategory>> watchReminderCategories() {
    return (_database.select(_database.reminderCategories)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .watch();
  }

  Future<List<ReminderCategory>> getReminderCategories() async {
    return (_database.select(_database.reminderCategories)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .get();
  }

  Future<String> createReminderCategory({
    required String name,
    String? iconKey,
    String? colorToken,
    bool isDefault = false,
    int sortOrder = 0,
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) async {
    final id = _idGenerator.newId();
    final syncIdentity = await _syncIdentity(intent: intent);

    await _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      await _database
          .into(_database.reminderCategories)
          .insert(
            ReminderCategoriesCompanion.insert(
              id: id,
              userId: Value(syncIdentity.userId),
              name: name,
              iconKey: Value(iconKey),
              colorToken: Value(colorToken),
              isDefault: Value(isDefault),
              sortOrder: Value(sortOrder),
              syncStatus: Value(syncIdentity.syncStatus),
              createdAt: Value(now),
              updatedAt: Value(now),
              version: const Value(1),
              sourceDeviceId: Value(syncIdentity.deviceId),
            ),
          );

      final inserted = (await _getReminderCategory(id))!;
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueCategoryUpsert(inserted, baseVersion: 0);
      }
    });

    return id;
  }

  Future<void> updateReminderCategory({
    required String id,
    required String name,
    String? iconKey,
    String? colorToken,
    bool? isDefault,
    int? sortOrder,
  }) async {
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getReminderCategory(id);
      if (existing == null || existing.deletedAt != null) return;

      final now = DateTime.now().toUtc();
      final updated = existing.copyWith(
        name: name,
        userId: Value(existing.userId ?? syncIdentity.userId),
        iconKey: Value(iconKey),
        colorToken: Value(colorToken),
        isDefault: isDefault ?? existing.isDefault,
        sortOrder: sortOrder ?? existing.sortOrder,
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.reminderCategories)
          .insertOnConflictUpdate(updated);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueCategoryUpsert(
          updated,
          baseVersion: baseVersionForLocalOnlyRow(
            syncStatus: existing.syncStatus,
            version: existing.version,
          ),
        );
      }
    });
  }

  Future<void> softDeleteReminderCategory(String id) async {
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getReminderCategory(id);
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
          .into(_database.reminderCategories)
          .insertOnConflictUpdate(deleted);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueCategoryDelete(
          deleted,
          baseVersion: baseVersionForLocalOnlyRow(
            syncStatus: existing.syncStatus,
            version: existing.version,
          ),
        );
      }
    });
  }

  Future<void> ensureDefaultReminderCategories() async {
    final existing =
        await (_database.select(_database.reminderCategories)
              ..where((t) => t.deletedAt.isNull())
              ..where((t) => t.isDefault.equals(true)))
            .get();

    if (existing.isNotEmpty) return;

    final defaults = [
      ('Personal', 'person_rounded', 'settings', 0),
      ('Worship', 'mosque_rounded', 'prayer', 1),
      ('Study', 'school_rounded', 'reading', 2),
      ('Family', 'family_restroom_rounded', 'dua', 3),
      ('Finance', 'account_balance_wallet_rounded', 'settings', 4),
      ('Health', 'favorite_rounded', 'amal', 5),
      ('Other', 'label_rounded', 'settings', 6),
    ];

    for (final def in defaults) {
      // Double check existence by name to avoid duplicate defaults
      final matches =
          await (_database.select(_database.reminderCategories)
                ..where((t) => t.name.equals(def.$1))
                ..where((t) => t.deletedAt.isNull()))
              .get();

      if (matches.isEmpty) {
        await createReminderCategory(
          name: def.$1,
          iconKey: def.$2,
          colorToken: def.$3,
          isDefault: true,
          sortOrder: def.$4,
          intent: SyncWriteIntent.systemGenerated,
        );
      }
    }
  }
}

Future<String?> _noCurrentUserId() async => null;
