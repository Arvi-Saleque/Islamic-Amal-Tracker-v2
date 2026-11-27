import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:islamic_amal_tracker_v2/core/sync/domain/device_only_settings.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_write_identity.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/sync/settings_sync_mapper.dart';

final syncDeviceIdServiceProvider = Provider<SyncDeviceIdService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return SyncDeviceIdService(SyncMetadataDao(db));
});

final syncOutboxWriterProvider = Provider<SyncOutboxWriter>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return SyncOutboxWriter(SyncOutboxDao(db));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final metadataDao = SyncMetadataDao(database);
  return SettingsRepository(
    database: database,
    outboxWriter: ref.watch(syncOutboxWriterProvider),
    deviceIdService: ref.watch(syncDeviceIdServiceProvider),
    currentUserIdReader: () =>
        metadataDao.getValue(SyncMetadataKeys.currentUserId),
  );
});

class SettingsRepository {
  SettingsRepository({
    required AppDatabase database,
    required SyncOutboxWriter outboxWriter,
    required SyncDeviceIdService deviceIdService,
    Future<String?> Function()? currentUserIdReader,
  }) : _database = database,
       _outboxWriter = outboxWriter,
       _deviceIdService = deviceIdService,
       _currentUserIdReader = currentUserIdReader ?? _noCurrentUserId,
       _requiresAttachedUserForSync = currentUserIdReader != null;

  final AppDatabase _database;
  final SyncOutboxWriter _outboxWriter;
  final SyncDeviceIdService _deviceIdService;
  final Future<String?> Function() _currentUserIdReader;
  final bool _requiresAttachedUserForSync;

  Future<String?> getSettingValue(String key) async {
    final query = _database.select(
      _database.appSettings,
    )..where((setting) => setting.key.equals(key) & setting.deletedAt.isNull());
    return (await query.getSingleOrNull())?.value;
  }

  Stream<String?> watchSettingValue(String key) {
    final query = _database.select(
      _database.appSettings,
    )..where((setting) => setting.key.equals(key) & setting.deletedAt.isNull());
    return query.watchSingleOrNull().map((setting) => setting?.value);
  }

  Future<Map<String, String>> getAllSettingValues() async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.deletedAt.isNull());
    final rows = await query.get();
    return {for (final row in rows) row.key: row.value};
  }

  Future<void> setSettingValue(
    String key,
    String value, {
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) {
    return setSettingValuesAtomic({key: value}, intent: intent);
  }

  Future<void> setSettingValuesAtomic(
    Map<String, String> values, {
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) {
    return updateSettingValuesAtomic(setValues: values, intent: intent);
  }

  Future<void> clearSettingValue(
    String key, {
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) {
    return clearSettingValuesAtomic([key], intent: intent);
  }

  Future<void> clearSettingValuesAtomic(
    Iterable<String> keys, {
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) {
    return updateSettingValuesAtomic(clearKeys: keys, intent: intent);
  }

  Future<void> updateSettingValuesAtomic({
    Map<String, String> setValues = const {},
    Iterable<String> clearKeys = const [],
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) async {
    final clearKeySet = clearKeys.toSet();
    final conflictingKeys = setValues.keys.where(clearKeySet.contains).toList();
    if (conflictingKeys.isNotEmpty) {
      throw ArgumentError.value(
        conflictingKeys,
        'keys',
        'A setting cannot be set and cleared in the same batch.',
      );
    }
    if (setValues.isEmpty && clearKeySet.isEmpty) return;

    final syncIdentity = await resolveSyncWriteIdentity(
      currentUserIdReader: _currentUserIdReader,
      requiresAttachedUserForSync: _requiresAttachedUserForSync,
      deviceIdService: _deviceIdService,
      intent: intent,
    );
    const mapper = SettingsSyncMapper();

    await _database.transaction(() async {
      for (final entry in setValues.entries) {
        final updatedRow = await _upsertSettingRow(
          key: entry.key,
          value: entry.value,
          syncIdentity: _identityFor(entry.key, syncIdentity),
        );

        if (updatedRow.shouldEnqueueSync) {
          await _outboxWriter.enqueueUpsert(
            tableName: SyncTableNames.appSettings,
            recordRemoteId: updatedRow.row.remoteId,
            payloadJson: mapper.toPayload(updatedRow.row),
            baseVersion: updatedRow.baseVersion,
          );
        }
      }

      for (final key in clearKeySet) {
        final updatedRow = await _softDeleteSettingRow(
          key: key,
          syncIdentity: _identityFor(key, syncIdentity),
        );
        if (updatedRow == null) continue;

        if (updatedRow.shouldEnqueueSync) {
          await _outboxWriter.enqueueDelete(
            tableName: SyncTableNames.appSettings,
            recordRemoteId: updatedRow.row.remoteId,
            payloadJson: mapper.toPayload(updatedRow.row),
            baseVersion: updatedRow.baseVersion,
          );
        }
      }
    });
  }

  /// A device-only setting (the app language) stays on this phone: written
  /// local-only and never queued for sync.
  SyncWriteIdentity _identityFor(String key, SyncWriteIdentity identity) {
    if (!isDeviceOnlySetting(key)) return identity;
    return SyncWriteIdentity(
      userId: null,
      deviceId: identity.deviceId,
      shouldEnqueueSync: false,
    );
  }

  Future<_UpdatedSettingRow> _upsertSettingRow({
    required String key,
    required String value,
    required SyncWriteIdentity syncIdentity,
  }) async {
    final existingQuery = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(key));
    final existing = await existingQuery.getSingleOrNull();

    final previousVersion = existing?.version ?? 0;
    final now = DateTime.now().toUtc();
    final wasLocalOnly =
        _requiresAttachedUserForSync &&
        (existing == null ||
            existing.syncStatus == SyncRecordStatuses.localOnly);
    final updatedRow = AppSetting(
      key: key,
      value: value,
      remoteId: existing?.remoteId ?? const Uuid().v4(),
      userId: isDeviceOnlySetting(key)
          ? null
          : existing?.userId ?? syncIdentity.userId,
      syncStatus: syncIdentity.syncStatus,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      deletedAt: null,
      version: previousVersion + 1,
      lastSyncedAt: null,
      sourceDeviceId: syncIdentity.deviceId,
    );

    // toCompanion(false) writes the null columns too: a data class insert
    // skips nulls, so an upsert never cleared deletedAt and a setting that
    // was cleared once could not be set again.
    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(updatedRow.toCompanion(false));

    return _UpdatedSettingRow(
      row: updatedRow,
      baseVersion: wasLocalOnly ? 0 : previousVersion,
      shouldEnqueueSync: syncIdentity.shouldEnqueueSync,
    );
  }

  Future<_UpdatedSettingRow?> _softDeleteSettingRow({
    required String key,
    required SyncWriteIdentity syncIdentity,
  }) async {
    final existingQuery = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(key));
    final existing = await existingQuery.getSingleOrNull();
    if (existing == null) return null;

    final now = DateTime.now().toUtc();
    final wasLocalOnly =
        _requiresAttachedUserForSync &&
        existing.syncStatus == SyncRecordStatuses.localOnly;
    final updatedRow = AppSetting(
      key: key,
      value: existing.value,
      remoteId: existing.remoteId,
      userId: existing.userId ?? syncIdentity.userId,
      syncStatus: syncIdentity.syncStatus,
      createdAt: existing.createdAt,
      updatedAt: now,
      deletedAt: now,
      version: existing.version + 1,
      lastSyncedAt: null,
      sourceDeviceId: syncIdentity.deviceId,
    );

    // toCompanion(false) writes the null columns too: a data class insert
    // skips nulls, so an upsert never cleared deletedAt and a setting that
    // was cleared once could not be set again.
    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(updatedRow.toCompanion(false));

    return _UpdatedSettingRow(
      row: updatedRow,
      baseVersion: wasLocalOnly ? 0 : existing.version,
      shouldEnqueueSync: syncIdentity.shouldEnqueueSync,
    );
  }
}

Future<String?> _noCurrentUserId() async => null;

class _UpdatedSettingRow {
  const _UpdatedSettingRow({
    required this.row,
    required this.baseVersion,
    required this.shouldEnqueueSync,
  });

  final AppSetting row;
  final int baseVersion;
  final bool shouldEnqueueSync;
}
