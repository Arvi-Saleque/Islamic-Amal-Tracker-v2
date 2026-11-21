import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/item_metadata_sync.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/routine_habit_filter.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/sync/sync_device_id_service.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/sync/sync_outbox_dao.dart';
import '../../../core/sync/sync_outbox_writer.dart';
import '../../../core/sync/sync_repository_transaction.dart';
import '../../../core/sync/sync_write_identity.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/tracker_edit_date_policy.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';
import 'dhikr_per_time.dart';
import 'log_snapshot_helper.dart';
import 'sync/daily_amal_sync_mapper.dart';
import 'sync/dhikr_sync_mapper.dart';
import 'sync/reading_sync_mapper.dart';
import 'sync/reflection_sync_mapper.dart';
import 'sync/tracker_sync_mapper.dart';
import '../../reminders/data/sync/reminder_sync_mapper.dart';
import 'tracker_action_event_repository.dart';
import 'package:uuid/uuid.dart';
import '../../../core/sync/local_sync_table_mapping.dart';

part 'tracker_repository_categories.dart';
part 'tracker_repository_items.dart';
part 'tracker_repository_daily_amal.dart';
part 'tracker_repository_dhikr.dart';
part 'tracker_repository_reading.dart';
part 'tracker_repository_reflection.dart';
part 'tracker_repository_routines.dart';
part 'tracker_repository_dua_bridge.dart';
part 'tracker_repository_metadata.dart';
part 'tracker_repository_metadata_repair.dart';
part 'tracker_repository_habits.dart';

final trackerRepositoryProvider = Provider<TrackerRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final metadataDao = SyncMetadataDao(database);
  return TrackerRepository(
    database: database,
    idGenerator: ref.watch(idGeneratorProvider),
    actionEventRepository: ref.watch(trackerActionEventRepositoryProvider),
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService: SyncDeviceIdService(SyncMetadataDao(database)),
    currentUserIdReader: () =>
        metadataDao.getValue(SyncMetadataKeys.currentUserId),
  );
});

class TrackerRepository {
  TrackerRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
    required SyncOutboxWriter outboxWriter,
    required SyncDeviceIdService deviceIdService,
    Future<String?> Function()? currentUserIdReader,
    TrackerActionEventRepository? actionEventRepository,
    DateTime Function()? nowProvider,
    bool enforceHistoricalEditWindow = true,
  }) : _database = database,
       _idGenerator = idGenerator,
       _outboxWriter = outboxWriter,
       _deviceIdService = deviceIdService,
       _currentUserIdReader = currentUserIdReader ?? _noCurrentUserId,
       _requiresAttachedUserForSync = currentUserIdReader != null,
       _nowProvider = nowProvider ?? DateTime.now,
       _enforceHistoricalEditWindow = enforceHistoricalEditWindow,
       _syncTransaction = SyncRepositoryTransaction(database),
       _actionEventRepository =
           actionEventRepository ??
           TrackerActionEventRepository(
             database: database,
             idGenerator: idGenerator,
           );

  final AppDatabase _database;
  final IdGenerator _idGenerator;
  final SyncOutboxWriter _outboxWriter;
  final SyncDeviceIdService _deviceIdService;
  final Future<String?> Function() _currentUserIdReader;
  final bool _requiresAttachedUserForSync;
  final DateTime Function() _nowProvider;
  final bool _enforceHistoricalEditWindow;
  final SyncRepositoryTransaction _syncTransaction;
  final TrackerActionEventRepository _actionEventRepository;
  static const _syncMapper = TrackerSyncMapper();
  static const _dailyAmalSyncMapper = DailyAmalSyncMapper();
  static const _readingSyncMapper = ReadingSyncMapper();
  static const _reflectionSyncMapper = ReflectionSyncMapper();
  static const _reminderSyncMapper = ReminderSyncMapper();

  void _requireEditableLogDate(DateTime date) {
    if (!_enforceHistoricalEditWindow) {
      return;
    }

    TrackerEditDatePolicy.requireEditable(date, now: _nowProvider());
  }

  Future<TrackerCategory?> _getTrackerCategory(String categoryId) {
    return (_database.select(
      _database.trackerCategories,
    )..where((category) => category.id.equals(categoryId))).getSingleOrNull();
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

  Future<void> _enqueueTrackerCategoryUpsert(
    TrackerCategory category, {
    required int baseVersion,
  }) {
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.trackerCategories,
      recordRemoteId: category.remoteId,
      payloadJson: _syncMapper.categoryToPayload(category),
      baseVersion: baseVersion,
    );
  }

  Future<TrackerItem?> _getTrackerItem(String trackerItemId) {
    return (_database.select(
      _database.trackerItems,
    )..where((item) => item.id.equals(trackerItemId))).getSingleOrNull();
  }

  Future<void> _enqueueTrackerItemUpsert(
    TrackerItem item, {
    required int baseVersion,
  }) async {
    final tableName = LocalSyncTableMappings.logicalWireNameForTrackerSection(
      item.section,
    );
    final category = await _getTrackerCategory(item.categoryId);
    final categoryRemoteId = category?.remoteId;

    final payloadJson = switch (tableName) {
      SyncTableNames.dhikrItems => const DhikrSyncMapper().itemToPayload(
        item,
        categoryRemoteId: categoryRemoteId,
      ),
      SyncTableNames.readingItems => _readingSyncMapper.itemToPayload(
        item,
        categoryRemoteId: categoryRemoteId,
      ),
      _ => _syncMapper.itemToPayload(item, categoryRemoteId: categoryRemoteId),
    };

    return _outboxWriter.enqueueUpsert(
      tableName: tableName,
      recordRemoteId: item.remoteId,
      payloadJson: payloadJson,
      baseVersion: baseVersion,
    );
  }

  Future<DailyAmalLog?> _getDailyAmalLog({
    required String trackerItemId,
    required DateTime logDate,
  }) {
    return (_database.select(_database.dailyAmalLogs)..where(
          (log) =>
              log.trackerItemId.equals(trackerItemId) &
              log.logDate.equalsValue(logDate),
        ))
        .getSingleOrNull();
  }

  Future<void> _enqueueDailyAmalLogUpsert(
    DailyAmalLog log, {
    required int baseVersion,
  }) async {
    final trackerItem = await _getTrackerItem(log.trackerItemId);
    await _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.dailyAmalLogs,
      recordRemoteId: log.remoteId,
      payloadJson: _dailyAmalSyncMapper.toPayload(
        log,
        trackerItemRemoteId: trackerItem?.remoteId,
      ),
      baseVersion: baseVersion,
    );
  }

  Future<ReadingLog?> _getReadingLog(String readingLogId) {
    return (_database.select(
      _database.readingLogs,
    )..where((log) => log.id.equals(readingLogId))).getSingleOrNull();
  }

  Future<void> _enqueueReadingLogUpsert(
    ReadingLog log, {
    required int baseVersion,
  }) async {
    final trackerItem = await _getTrackerItem(log.trackerItemId);
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.readingLogs,
      recordRemoteId: log.remoteId,
      payloadJson: _readingSyncMapper.toPayload(
        log,
        trackerItemRemoteId: trackerItem?.remoteId,
      ),
      baseVersion: baseVersion,
    );
  }

  Future<GunahLog?> _getGunahLog(String gunahLogId) {
    return (_database.select(
      _database.gunahLogs,
    )..where((log) => log.id.equals(gunahLogId))).getSingleOrNull();
  }

  Future<void> _enqueueReflectionLogUpsert(
    GunahLog log, {
    required int baseVersion,
  }) async {
    final trackerItem = await _getTrackerItem(log.trackerItemId);
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.reflectionLogs,
      recordRemoteId: log.remoteId,
      payloadJson: _reflectionSyncMapper.toPayload(
        log,
        trackerItemRemoteId: trackerItem?.remoteId,
      ),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueueReflectionLogDelete(
    GunahLog log, {
    required int baseVersion,
  }) async {
    final trackerItem = await _getTrackerItem(log.trackerItemId);
    return _outboxWriter.enqueueDelete(
      tableName: SyncTableNames.reflectionLogs,
      recordRemoteId: log.remoteId,
      payloadJson: _reflectionSyncMapper.toPayload(
        log,
        trackerItemRemoteId: trackerItem?.remoteId,
      ),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueueDhikrLogUpsert(
    DhikrLog log, {
    required int baseVersion,
  }) async {
    final trackerItem = await _getTrackerItem(log.trackerItemId);
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.dhikrLogs,
      recordRemoteId: log.remoteId,
      payloadJson: const DhikrSyncMapper().toPayload(
        log,
        trackerItemRemoteId: trackerItem?.remoteId,
      ),
      baseVersion: baseVersion,
    );
  }

  Future<void> _updateTrackerItemAndEnqueue({
    required String trackerItemId,
    Future<void> Function(TrackerItem existing)? validate,
    required TrackerItem Function(
      TrackerItem existing,
      DateTime now,
      SyncWriteIdentity syncIdentity,
    )
    update,
  }) async {
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getTrackerItem(trackerItemId);
      if (existing == null || existing.deletedAt != null) return;

      final validateExisting = validate;
      if (validateExisting != null) {
        await validateExisting(existing);
      }

      final updatedItem = update(
        existing,
        DateTime.now().toUtc(),
        syncIdentity,
      );
      await _database
          .into(_database.trackerItems)
          .insertOnConflictUpdate(updatedItem.toCompanion(false));
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueTrackerItemUpsert(
          updatedItem,
          baseVersion: _baseVersionForLocalSyncRow(existing),
        );
      }
    });
  }

  Future<void> _updateTrackerItemRoutineSlot({
    required String trackerItemId,
    required String? routineSlot,
  }) {
    return _updateTrackerItemAndEnqueue(
      trackerItemId: trackerItemId,
      update: (existing, now, syncIdentity) => existing.copyWith(
        userId: Value(existing.userId ?? syncIdentity.userId),
        routineSlot: Value(routineSlot),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      ),
    );
  }

  Future<List<ReminderRule>> _softDeleteReminderRulesForTrackerItem({
    required String trackerItemId,
    required DateTime now,
    required SyncWriteIdentity syncIdentity,
  }) async {
    final linkedRules =
        await (_database.select(_database.reminderRules)..where(
              (rule) =>
                  rule.targetType.equals(ReminderTargetType.trackerItem.value) &
                  rule.targetId.equals(trackerItemId) &
                  rule.deletedAt.isNull(),
            ))
            .get();

    for (final rule in linkedRules) {
      final deletedRule = rule.copyWith(
        userId: Value(rule.userId ?? syncIdentity.userId),
        isEnabled: false,
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        deletedAt: Value(now),
        version: rule.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.reminderRules)
          .insertOnConflictUpdate(deletedRule);

      if (syncIdentity.shouldEnqueueSync) {
        String? categoryRemoteId;
        if (rule.categoryId != null) {
          final category =
              await (_database.select(_database.reminderCategories)
                    ..where((category) => category.id.equals(rule.categoryId!)))
                  .getSingleOrNull();
          categoryRemoteId = category?.remoteId;
        }

        await _outboxWriter.enqueueDelete(
          tableName: SyncTableNames.reminderRules,
          recordRemoteId: deletedRule.remoteId,
          payloadJson: _reminderSyncMapper.ruleToPayload(
            deletedRule,
            categoryRemoteId: categoryRemoteId,
          ),
          baseVersion: _baseVersionForLocalSyncRow(rule),
        );
      }
    }

    return linkedRules;
  }

  Future<void> _softDeleteTrackerCategory({
    required TrackerCategory category,
    required DateTime now,
    required SyncWriteIdentity syncIdentity,
  }) async {
    final deletedCategory = category.copyWith(
      userId: Value(category.userId ?? syncIdentity.userId),
      isArchived: true,
      syncStatus: syncIdentity.syncStatus,
      updatedAt: now,
      deletedAt: Value(now),
      version: category.version + 1,
      sourceDeviceId: Value(syncIdentity.deviceId),
    );

    await _database
        .into(_database.trackerCategories)
        .insertOnConflictUpdate(deletedCategory.toCompanion(false));
    if (syncIdentity.shouldEnqueueSync) {
      await _outboxWriter.enqueueDelete(
        tableName: SyncTableNames.trackerCategories,
        recordRemoteId: deletedCategory.remoteId,
        payloadJson: _syncMapper.categoryToPayload(deletedCategory),
        baseVersion: _baseVersionForLocalSyncRow(category),
      );
    }
  }

  Future<List<ReminderRule>> _softDeleteTrackerItem({
    required TrackerItem item,
    required DateTime now,
    required SyncWriteIdentity syncIdentity,
  }) async {
    final deletedItem = item.copyWith(
      userId: Value(item.userId ?? syncIdentity.userId),
      isArchived: true,
      reminderEnabled: false,
      syncStatus: syncIdentity.syncStatus,
      updatedAt: now,
      deletedAt: Value(now),
      version: item.version + 1,
      sourceDeviceId: Value(syncIdentity.deviceId),
    );

    await _database
        .into(_database.trackerItems)
        .insertOnConflictUpdate(deletedItem.toCompanion(false));

    final linkedReminderRules = await _softDeleteReminderRulesForTrackerItem(
      trackerItemId: item.id,
      now: now,
      syncIdentity: syncIdentity,
    );

    final category = await _getTrackerCategory(item.categoryId);
    final categoryRemoteId = category?.remoteId;

    final tableName = LocalSyncTableMappings.logicalWireNameForTrackerSection(
      deletedItem.section,
    );
    final payloadJson = switch (tableName) {
      SyncTableNames.dhikrItems => const DhikrSyncMapper().itemToPayload(
        deletedItem,
        categoryRemoteId: categoryRemoteId,
      ),
      SyncTableNames.readingItems => _readingSyncMapper.itemToPayload(
        deletedItem,
        categoryRemoteId: categoryRemoteId,
      ),
      _ => _syncMapper.itemToPayload(
        deletedItem,
        categoryRemoteId: categoryRemoteId,
      ),
    };

    if (syncIdentity.shouldEnqueueSync) {
      await _outboxWriter.enqueueDelete(
        tableName: tableName,
        recordRemoteId: deletedItem.remoteId,
        payloadJson: payloadJson,
        baseVersion: _baseVersionForLocalSyncRow(item),
      );
    }

    return linkedReminderRules;
  }

  Future<void> _recordTrackerAction({
    required TrackerLogSnapshot snapshot,
    required SmartItemType itemType,
    required String trackerItemId,
    required SmartActionType actionType,
    required SmartEventSource source,
    required DateTime actionAt,
    double? valueDelta,
    double? valueBefore,
    double? valueAfter,
    String? metadataJson,
  }) {
    return _actionEventRepository.recordAction(
      userId: snapshot.userId,
      itemType: itemType,
      itemId: trackerItemId,
      actionType: actionType,
      actionAt: actionAt,
      routineSlot: _smartRoutineSlotFromValue(snapshot.routineSlot),
      valueDelta: valueDelta,
      valueBefore: valueBefore,
      valueAfter: valueAfter,
      source: source,
      metadataJson: metadataJson,
    );
  }
}

Future<String?> _noCurrentUserId() async => null;

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return null;
  }
  return trimmed;
}

int _baseVersionForLocalSyncRow(dynamic row) {
  return baseVersionForLocalOnlyRow(
    syncStatus: row.syncStatus as String,
    version: row.version as int,
  );
}

Value<T?> _snapshotValueIfMissing<T>(T? existingValue, T? snapshotValue) {
  if (existingValue != null) {
    return const Value.absent();
  }
  return Value(snapshotValue);
}

SmartRoutineSlot? _smartRoutineSlotFromValue(String? value) {
  for (final slot in SmartRoutineSlot.values) {
    if (slot.value == value) return slot;
  }
  return null;
}

class AddDuaToRoutineResult {
  const AddDuaToRoutineResult({
    required this.trackerItemId,
    required this.wasCreated,
  });

  final String trackerItemId;
  final bool wasCreated;
}
