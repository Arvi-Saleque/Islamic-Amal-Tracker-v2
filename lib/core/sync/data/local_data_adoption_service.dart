import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/device_only_settings.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/local_sync_table_mapping.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/data/sync/planner_sync.dart';
import 'package:islamic_amal_tracker_v2/src/features/goals/data/sync/goals_sync.dart';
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
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

enum AdoptionResult { adopted, alreadyAttached, accountMismatch }

final localDataAdoptionServiceProvider = Provider<LocalDataAdoptionService>((
  ref,
) {
  final database = ref.watch(appDatabaseProvider);
  final metadataRepository = ref.watch(syncMetadataRepositoryProvider);
  return LocalDataAdoptionService(
    database: database,
    metadataRepository: metadataRepository,
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
  );
});

class LocalDataAdoptionService {
  const LocalDataAdoptionService({
    required AppDatabase database,
    required SyncMetadataRepository metadataRepository,
    required SyncOutboxWriter outboxWriter,
  }) : _database = database,
       _metadataRepository = metadataRepository,
       _outboxWriter = outboxWriter;

  final AppDatabase _database;
  final SyncMetadataRepository _metadataRepository;
  final SyncOutboxWriter _outboxWriter;

  /// Day planner and goal rows that never reached the cloud (made before
  /// they synced, or as a guest) are given to the account and queued. Safe
  /// to call on every sign-in; it does nothing when there are none.
  Future<int> adoptLocalPlannerData(String currentUserId) async {
    final deviceId = await _metadataRepository.ensureDeviceId();
    return _database.transaction(() async {
      final planner = await adoptLocalPlannerRows(
        _database,
        _outboxWriter,
        userId: currentUserId,
        deviceId: deviceId,
      );
      final goals = await adoptLocalGoalRows(
        _database,
        _outboxWriter,
        userId: currentUserId,
        deviceId: deviceId,
      );
      return planner + goals;
    });
  }

  Future<void> repairMissingDefaultCategories(String currentUserId) async {
    final deviceId = await _metadataRepository.ensureDeviceId();
    await _database.transaction(() async {
      final now = DateTime.now().toUtc();

      // Deleted rows stay local: a guest core reminder retired by the
      // adoption merge must not be uploaded later.
      final allLocalCategories =
          await (_database.select(_database.trackerCategories)..where(
                (t) =>
                    t.syncStatus.equals(SyncRecordStatuses.localOnly) &
                    t.deletedAt.isNull(),
              ))
              .get();

      final allLocalItems =
          await (_database.select(_database.trackerItems)..where(
                (t) =>
                    t.syncStatus.equals(SyncRecordStatuses.localOnly) &
                    t.deletedAt.isNull(),
              ))
              .get();

      final allLocalReminderCategories =
          await (_database.select(_database.reminderCategories)..where(
                (t) =>
                    t.syncStatus.equals(SyncRecordStatuses.localOnly) &
                    t.deletedAt.isNull(),
              ))
              .get();

      final allLocalReminderRules =
          await (_database.select(_database.reminderRules)..where(
                (t) =>
                    t.syncStatus.equals(SyncRecordStatuses.localOnly) &
                    t.deletedAt.isNull(),
              ))
              .get();

      final trackerCategories = allLocalCategories
          .where(
            (c) =>
                c.isDefault && (c.userId == null || c.userId == currentUserId),
          )
          .toList();
      final trackerItems = allLocalItems
          .where(
            (i) =>
                i.isDefault && (i.userId == null || i.userId == currentUserId),
          )
          .toList();
      final reminderCategories = allLocalReminderCategories
          .where(
            (c) =>
                c.isDefault && (c.userId == null || c.userId == currentUserId),
          )
          .toList();
      final reminderRules = allLocalReminderRules
          .where(
            (r) => r.isCore && (r.userId == null || r.userId == currentUserId),
          )
          .toList();

      if (trackerCategories.isEmpty &&
          trackerItems.isEmpty &&
          reminderCategories.isEmpty &&
          reminderRules.isEmpty) {
        return;
      }

      final pUserId = Value<String?>(currentUserId);
      final pDeviceId = Value<String?>(deviceId);
      const pStatus = SyncRecordStatuses.pending;

      for (final row in trackerCategories) {
        final updated = row.copyWith(
          userId: pUserId,
          syncStatus: pStatus,
          updatedAt: now,
          sourceDeviceId: pDeviceId,
        );
        final payload = const TrackerSyncMapper().categoryToPayload(updated);
        await _outboxWriter.enqueueOrReplacePendingUpsert(
          tableName: SyncTableNames.trackerCategories,
          recordRemoteId: updated.remoteId,
          payloadJson: payload,
          baseVersion: updated.version,
        );
        await _database
            .into(_database.trackerCategories)
            .insertOnConflictUpdate(updated);
      }

      for (final row in trackerItems) {
        final updated = row.copyWith(
          userId: pUserId,
          syncStatus: pStatus,
          updatedAt: now,
          sourceDeviceId: pDeviceId,
        );
        final cat = await (_database.select(
          _database.trackerCategories,
        )..where((t) => t.id.equals(row.categoryId))).getSingleOrNull();
        final tableName =
            LocalSyncTableMappings.logicalWireNameForTrackerSection(
              row.section,
            );
        final payload = switch (tableName) {
          SyncTableNames.dhikrItems => const DhikrSyncMapper().itemToPayload(
            updated,
            categoryRemoteId: cat?.remoteId,
          ),
          SyncTableNames.readingItems =>
            const ReadingSyncMapper().itemToPayload(
              updated,
              categoryRemoteId: cat?.remoteId,
            ),
          _ => const TrackerSyncMapper().itemToPayload(
            updated,
            categoryRemoteId: cat?.remoteId,
          ),
        };
        await _outboxWriter.enqueueOrReplacePendingUpsert(
          tableName: tableName,
          recordRemoteId: updated.remoteId,
          payloadJson: payload,
          baseVersion: updated.version,
        );
        await _database
            .into(_database.trackerItems)
            .insertOnConflictUpdate(updated);
      }

      for (final row in reminderCategories) {
        final updated = row.copyWith(
          userId: pUserId,
          syncStatus: pStatus,
          updatedAt: now,
          sourceDeviceId: pDeviceId,
        );
        final payload = const ReminderSyncMapper().categoryToPayload(updated);
        await _outboxWriter.enqueueOrReplacePendingUpsert(
          tableName: SyncTableNames.reminderCategories,
          recordRemoteId: updated.remoteId,
          payloadJson: payload,
          baseVersion: updated.version,
        );
        await _database
            .into(_database.reminderCategories)
            .insertOnConflictUpdate(updated);
      }

      for (final row in reminderRules) {
        final updated = row.copyWith(
          userId: pUserId,
          syncStatus: pStatus,
          updatedAt: now,
          sourceDeviceId: pDeviceId,
        );
        String? categoryRemoteId;
        if (row.categoryId != null) {
          final category = await (_database.select(
            _database.reminderCategories,
          )..where((t) => t.id.equals(row.categoryId!))).getSingleOrNull();
          categoryRemoteId = category?.remoteId;
        }
        final payload = const ReminderSyncMapper().ruleToPayload(
          updated,
          categoryRemoteId: categoryRemoteId,
        );
        await _outboxWriter.enqueueOrReplacePendingUpsert(
          tableName: SyncTableNames.reminderRules,
          recordRemoteId: updated.remoteId,
          payloadJson: payload,
          baseVersion: updated.version,
        );
        await _database
            .into(_database.reminderRules)
            .insertOnConflictUpdate(updated);
      }
    });
  }

  Future<AdoptionResult> adoptLocalData(String currentUserId) async {
    final attachedUserId = await _metadataRepository.getAttachedCloudUserId();
    final deviceId = await _metadataRepository.ensureDeviceId();

    if (attachedUserId == null) {
      await _database.transaction(() async {
        final now = DateTime.now().toUtc();

        // 1. Fetch anonymous rows
        final prayerLogs = await (_database.select(
          _database.prayerLogs,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final trackerCategories = await (_database.select(
          _database.trackerCategories,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final trackerItems = await (_database.select(
          _database.trackerItems,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final dailyAmalLogs = await (_database.select(
          _database.dailyAmalLogs,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final dhikrLogs = await (_database.select(
          _database.dhikrLogs,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final readingLogs = await (_database.select(
          _database.readingLogs,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final gunahLogs = await (_database.select(
          _database.gunahLogs,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final kazaTrackers = await (_database.select(
          _database.kazaTrackers,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final kazaLogs = await (_database.select(
          _database.kazaLogs,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final reminderCategories = await (_database.select(
          _database.reminderCategories,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final reminderRules = await (_database.select(
          _database.reminderRules,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final duaUserStates = await (_database.select(
          _database.duaUserStates,
        )..where((t) => _adoptableUserRow(t.userId))).get();
        final appSettings =
            await (_database.select(_database.appSettings)..where(
                  (t) =>
                      _adoptableUserRow(t.userId) &
                      t.key.isNotIn(deviceOnlySettingKeys),
                ))
                .get();

        // 2. Update all tables
        final valUserId = Value(currentUserId);
        const valStatus = Value(SyncRecordStatuses.pending);
        final valUpdatedAt = Value(now);
        final valDeviceId = Value(deviceId);

        // Default/core rows use the same pending-sync contract as user-created
        // rows once the anonymous database is attached to an account.
        await (_database.update(
          _database.trackerCategories,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          TrackerCategoriesCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );

        await (_database.update(
          _database.trackerItems,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          TrackerItemsCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );

        await (_database.update(
          _database.reminderCategories,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          ReminderCategoriesCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );

        await (_database.update(
          _database.reminderRules,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          ReminderRulesCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );

        // Tables that are purely user generated
        await (_database.update(
          _database.prayerLogs,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          PrayerLogsCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );
        await (_database.update(
          _database.dailyAmalLogs,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          DailyAmalLogsCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );
        await (_database.update(
          _database.dhikrLogs,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          DhikrLogsCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );
        await (_database.update(
          _database.readingLogs,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          ReadingLogsCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );
        await (_database.update(
          _database.gunahLogs,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          GunahLogsCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );
        await (_database.update(
          _database.kazaTrackers,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          KazaTrackersCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );
        await (_database.update(
          _database.kazaLogs,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          KazaLogsCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );
        await (_database.update(
          _database.duaUserStates,
        )..where((t) => _adoptableUserRow(t.userId))).write(
          DuaUserStatesCompanion(
            userId: valUserId,
            syncStatus: valStatus,
            updatedAt: valUpdatedAt,
            sourceDeviceId: valDeviceId,
          ),
        );
        await (_database.update(_database.appSettings)..where(
              (t) =>
                  _adoptableUserRow(t.userId) &
                  t.key.isNotIn(deviceOnlySettingKeys),
            ))
            .write(
              AppSettingsCompanion(
                userId: valUserId,
                syncStatus: valStatus,
                updatedAt: valUpdatedAt,
                sourceDeviceId: valDeviceId,
              ),
            );
        // 3. Generate Payloads
        final pUserId = Value<String?>(currentUserId);
        final pDeviceId = Value<String?>(deviceId);
        const pStatus = SyncRecordStatuses.pending;

        for (final row in prayerLogs) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final payload = const PrayerSyncMapper().toPayload(updated);
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.prayerLogs,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in trackerCategories) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final payload = const TrackerSyncMapper().categoryToPayload(updated);
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.trackerCategories,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in trackerItems) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final cat = await (_database.select(
            _database.trackerCategories,
          )..where((t) => t.id.equals(row.categoryId))).getSingleOrNull();
          final categoryRemoteId = cat?.remoteId;

          final tableName =
              LocalSyncTableMappings.logicalWireNameForTrackerSection(
                row.section,
              );
          final payload = switch (tableName) {
            SyncTableNames.dhikrItems => const DhikrSyncMapper().itemToPayload(
              updated,
              categoryRemoteId: categoryRemoteId,
            ),
            SyncTableNames.readingItems =>
              const ReadingSyncMapper().itemToPayload(
                updated,
                categoryRemoteId: categoryRemoteId,
              ),
            _ => const TrackerSyncMapper().itemToPayload(
              updated,
              categoryRemoteId: categoryRemoteId,
            ),
          };
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: tableName,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in dailyAmalLogs) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final item = await (_database.select(
            _database.trackerItems,
          )..where((t) => t.id.equals(row.trackerItemId))).getSingleOrNull();
          final payload = const DailyAmalSyncMapper().toPayload(
            updated,
            trackerItemRemoteId: item?.remoteId,
          );
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.dailyAmalLogs,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in dhikrLogs) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final item = await (_database.select(
            _database.trackerItems,
          )..where((t) => t.id.equals(row.trackerItemId))).getSingleOrNull();
          final payload = const DhikrSyncMapper().toPayload(
            updated,
            trackerItemRemoteId: item?.remoteId,
          );
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.dhikrLogs,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in readingLogs) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final item = await (_database.select(
            _database.trackerItems,
          )..where((t) => t.id.equals(row.trackerItemId))).getSingleOrNull();
          final payload = const ReadingSyncMapper().toPayload(
            updated,
            trackerItemRemoteId: item?.remoteId,
          );
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.readingLogs,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in gunahLogs) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final payload = const ReflectionSyncMapper().toPayload(updated);
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.reflectionLogs,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in kazaTrackers) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final payload = const KazaSyncMapper().trackerToPayload(updated);
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.kazaTrackers,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in kazaLogs) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final payload = const KazaSyncMapper().logToPayload(updated);
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.kazaLogs,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in reminderCategories) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final payload = const ReminderSyncMapper().categoryToPayload(updated);
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.reminderCategories,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in reminderRules) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          String? categoryRemoteId;
          if (row.categoryId != null) {
            final cat = await (_database.select(
              _database.reminderCategories,
            )..where((t) => t.id.equals(row.categoryId!))).getSingleOrNull();
            categoryRemoteId = cat?.remoteId;
          }
          final payload = const ReminderSyncMapper().ruleToPayload(
            updated,
            categoryRemoteId: categoryRemoteId,
          );
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.reminderRules,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in duaUserStates) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final payload = const DuaUserStateSyncMapper().toPayload(updated);
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.duaUserStates,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        for (final row in appSettings) {
          final updated = row.copyWith(
            userId: pUserId,
            syncStatus: pStatus,
            updatedAt: now,
            sourceDeviceId: pDeviceId,
          );
          final payload = const SettingsSyncMapper().toPayload(updated);
          await _outboxWriter.enqueueOrReplacePendingUpsert(
            tableName: SyncTableNames.appSettings,
            recordRemoteId: updated.remoteId,
            payloadJson: payload,
            baseVersion: updated.version,
          );
        }

        // Day planner tables (own references, see adoptLocalPlannerRows).
        await adoptLocalPlannerRows(
          _database,
          _outboxWriter,
          userId: currentUserId,
          deviceId: deviceId,
        );
        // Goal tables (planner phase 2b, same way).
        await adoptLocalGoalRows(
          _database,
          _outboxWriter,
          userId: currentUserId,
          deviceId: deviceId,
        );

        // Secure key values inside the same transaction
        await _database
            .into(_database.syncMetadata)
            .insertOnConflictUpdate(
              SyncMetadataCompanion.insert(
                key: 'attached_cloud_user_id',
                value: valUserId,
                updatedAt: valUpdatedAt,
              ),
            );
        await _database
            .into(_database.syncMetadata)
            .insertOnConflictUpdate(
              SyncMetadataCompanion.insert(
                key: 'current_user_id',
                value: valUserId,
                updatedAt: valUpdatedAt,
              ),
            );
        // The account may already have its own default categories and core
        // reminders in the cloud. Hold pushing until one full pull has
        // brought them, so the sync engine can merge the guest's copies into
        // them instead of uploading duplicates.
        await _database
            .into(_database.syncMetadata)
            .insertOnConflictUpdate(
              SyncMetadataCompanion.insert(
                key: SyncMetadataKeys.pullBeforePushPending,
                value: const Value('1'),
                updatedAt: valUpdatedAt,
              ),
            );
      });

      return AdoptionResult.adopted;
    } else if (attachedUserId == currentUserId) {
      await _metadataRepository.setCurrentUserId(currentUserId);
      return AdoptionResult.alreadyAttached;
    } else {
      return AdoptionResult.accountMismatch;
    }
  }
}

Expression<bool> _adoptableUserRow(Expression<String> userId) {
  return userId.isNull();
}
