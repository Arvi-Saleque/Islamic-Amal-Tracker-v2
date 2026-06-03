import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/data/sync/dua_user_state_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/sync/kaza_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/sync/prayer_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/sync/reminder_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/sync/settings_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/daily_amal_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/dhikr_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/reading_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/reflection_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/tracker_sync_mapper.dart';

/// Result of the local data adoption operation.
enum AdoptionResult {
  /// Local data was successfully adopted and the account was attached.
  adopted,

  /// The device was already attached to this account, so we just set current_user_id.
  alreadyAttached,

  /// The device is already bound to a different cloud account, so adoption is blocked.
  accountMismatch,
}

/// Riverpod provider for [LocalDataAdoptionService].
final localDataAdoptionServiceProvider = Provider<LocalDataAdoptionService>((
  ref,
) {
  final database = ref.watch(appDatabaseProvider);
  final metadataRepository = ref.watch(syncMetadataRepositoryProvider);
  return LocalDataAdoptionService(
    database: database,
    metadataRepository: metadataRepository,
    outboxDao: SyncOutboxDao(database),
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
  );
});

/// Service responsible for transactionally adopting offline data when linking a cloud account.
class LocalDataAdoptionService {
  const LocalDataAdoptionService({
    required AppDatabase database,
    required SyncMetadataRepository metadataRepository,
    required SyncOutboxDao outboxDao,
    required SyncOutboxWriter outboxWriter,
  }) : _database = database,
       _metadataRepository = metadataRepository,
       _outboxDao = outboxDao,
       _outboxWriter = outboxWriter;

  final AppDatabase _database;
  final SyncMetadataRepository _metadataRepository;
  final SyncOutboxDao _outboxDao;
  final SyncOutboxWriter _outboxWriter;

  /// Transactionally adopts all local user rows with `userId = null` to the current [currentUserId].
  /// Refreshes all pending sync_outbox payloads to match the new identity.
  Future<AdoptionResult> adoptLocalData(String currentUserId) async {
    final attachedUserId = await _metadataRepository.getAttachedCloudUserId();

    if (attachedUserId == null) {
      // First login! Adopt rows where userId is null inside a transaction
      await _database.transaction(() async {
        // Adopt all 13 physical required Drift SQLite tables
        await (_database.update(_database.prayerLogs)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(PrayerLogsCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.trackerCategories)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(TrackerCategoriesCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.trackerItems)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(TrackerItemsCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.dailyAmalLogs)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(DailyAmalLogsCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.dhikrLogs)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(DhikrLogsCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.readingLogs)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(ReadingLogsCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.gunahLogs)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(GunahLogsCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.kazaTrackers)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(KazaTrackersCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.kazaLogs)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(KazaLogsCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.reminderCategories)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(ReminderCategoriesCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.reminderRules)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(ReminderRulesCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.duaUserStates)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(DuaUserStatesCompanion(userId: Value(currentUserId)));

        await (_database.update(_database.appSettings)..where(
              (tbl) => _adoptableUserRow(
                tbl.userId,
                tbl.syncStatus,
                tbl.sourceDeviceId,
              ),
            ))
            .write(AppSettingsCompanion(userId: Value(currentUserId)));

        // Refresh all pending outbox payloads
        await _refreshPendingOutboxPayloads();

        // Secure key values inside the same transaction
        final now = DateTime.now().toUtc();
        await _database
            .into(_database.syncMetadata)
            .insertOnConflictUpdate(
              SyncMetadataCompanion.insert(
                key: 'attached_cloud_user_id',
                value: Value(currentUserId),
                updatedAt: Value(now),
              ),
            );
        await _database
            .into(_database.syncMetadata)
            .insertOnConflictUpdate(
              SyncMetadataCompanion.insert(
                key: 'current_user_id',
                value: Value(currentUserId),
                updatedAt: Value(now),
              ),
            );
      });

      return AdoptionResult.adopted;
    } else if (attachedUserId == currentUserId) {
      // Normal login: same account. Just set current user
      await _metadataRepository.setCurrentUserId(currentUserId);
      return AdoptionResult.alreadyAttached;
    } else {
      // Account Mismatch! Block adoption
      return AdoptionResult.accountMismatch;
    }
  }

  Future<void> _refreshPendingOutboxPayloads() async {
    final pendingOps = await _outboxDao.getPendingOperations(limit: 1000);
    for (final op in pendingOps) {
      if (op.operationType != SyncOperationTypes.upsert) continue;

      final tableName = op.recordTableName;
      final remoteId = op.recordRemoteId;
      final baseVersion = op.baseVersion ?? 1;

      switch (tableName) {
        case 'prayer_logs':
          final row = await (_database.select(
            _database.prayerLogs,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final payload = const PrayerSyncMapper().toPayload(row);
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'tracker_categories':
          final row = await (_database.select(
            _database.trackerCategories,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final payload = const TrackerSyncMapper().categoryToPayload(row);
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'tracker_items':
          final row = await (_database.select(
            _database.trackerItems,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final cat = await (_database.select(
              _database.trackerCategories,
            )..where((t) => t.id.equals(row.categoryId))).getSingleOrNull();
            final categoryRemoteId = cat?.remoteId;
            final payload = const TrackerSyncMapper().itemToPayload(
              row,
              categoryRemoteId: categoryRemoteId,
            );
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'dhikr_items':
          final row = await (_database.select(
            _database.trackerItems,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final cat = await (_database.select(
              _database.trackerCategories,
            )..where((t) => t.id.equals(row.categoryId))).getSingleOrNull();
            final categoryRemoteId = cat?.remoteId;
            final payload = const DhikrSyncMapper().itemToPayload(
              row,
              categoryRemoteId: categoryRemoteId,
            );
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'reading_items':
          final row = await (_database.select(
            _database.trackerItems,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final cat = await (_database.select(
              _database.trackerCategories,
            )..where((t) => t.id.equals(row.categoryId))).getSingleOrNull();
            final categoryRemoteId = cat?.remoteId;
            final payload = const ReadingSyncMapper().itemToPayload(
              row,
              categoryRemoteId: categoryRemoteId,
            );
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'daily_amal_logs':
          final row = await (_database.select(
            _database.dailyAmalLogs,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final item = await (_database.select(
              _database.trackerItems,
            )..where((t) => t.id.equals(row.trackerItemId))).getSingleOrNull();
            final trackerItemRemoteId = item?.remoteId;
            final payload = const DailyAmalSyncMapper().toPayload(
              row,
              trackerItemRemoteId: trackerItemRemoteId,
            );
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'dhikr_logs':
          final row = await (_database.select(
            _database.dhikrLogs,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final item = await (_database.select(
              _database.trackerItems,
            )..where((t) => t.id.equals(row.trackerItemId))).getSingleOrNull();
            final trackerItemRemoteId = item?.remoteId;
            final payload = const DhikrSyncMapper().toPayload(
              row,
              trackerItemRemoteId: trackerItemRemoteId,
            );
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'reading_logs':
          final row = await (_database.select(
            _database.readingLogs,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final item = await (_database.select(
              _database.trackerItems,
            )..where((t) => t.id.equals(row.trackerItemId))).getSingleOrNull();
            final trackerItemRemoteId = item?.remoteId;
            final payload = const ReadingSyncMapper().toPayload(
              row,
              trackerItemRemoteId: trackerItemRemoteId,
            );
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'reflection_logs':
          final row = await (_database.select(
            _database.gunahLogs,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final item = await (_database.select(
              _database.trackerItems,
            )..where((t) => t.id.equals(row.trackerItemId))).getSingleOrNull();
            final trackerItemRemoteId = item?.remoteId;
            final payload = const ReflectionSyncMapper().toPayload(
              row,
              trackerItemRemoteId: trackerItemRemoteId,
            );
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'kaza_trackers':
          final row = await (_database.select(
            _database.kazaTrackers,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final payload = const KazaSyncMapper().trackerToPayload(row);
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'kaza_logs':
          final row = await (_database.select(
            _database.kazaLogs,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final payload = const KazaSyncMapper().logToPayload(row);
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'reminder_categories':
          final row = await (_database.select(
            _database.reminderCategories,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final payload = const ReminderSyncMapper().categoryToPayload(row);
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'reminder_rules':
          final row = await (_database.select(
            _database.reminderRules,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            String? categoryRemoteId;
            if (row.categoryId != null) {
              final cat = await (_database.select(
                _database.reminderCategories,
              )..where((t) => t.id.equals(row.categoryId!))).getSingleOrNull();
              categoryRemoteId = cat?.remoteId;
            }
            final payload = const ReminderSyncMapper().ruleToPayload(
              row,
              categoryRemoteId: categoryRemoteId,
            );
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'dua_user_states':
          final row = await (_database.select(
            _database.duaUserStates,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final payload = const DuaUserStateSyncMapper().toPayload(row);
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;

        case 'app_settings':
          final row = await (_database.select(
            _database.appSettings,
          )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
          if (row != null) {
            final payload = const SettingsSyncMapper().toPayload(row);
            await _outboxWriter.enqueueOrReplacePendingUpsert(
              tableName: tableName,
              recordRemoteId: remoteId,
              payloadJson: payload,
              baseVersion: baseVersion,
            );
          }
          break;
      }
    }
  }
}

Expression<bool> _adoptableUserRow(
  Expression<String> userId,
  Expression<String> syncStatus,
  Expression<String> sourceDeviceId,
) {
  return userId.isNull() &
      (syncStatus.equals(SyncRecordStatuses.localOnly).not() |
          sourceDeviceId.isNotNull());
}
