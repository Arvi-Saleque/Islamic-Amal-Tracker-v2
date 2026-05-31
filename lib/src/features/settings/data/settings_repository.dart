import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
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
  return SettingsRepository(
    database: ref.watch(appDatabaseProvider),
    outboxWriter: ref.watch(syncOutboxWriterProvider),
    deviceIdService: ref.watch(syncDeviceIdServiceProvider),
  );
});

class SettingsRepository {
  SettingsRepository({
    required AppDatabase database,
    required SyncOutboxWriter outboxWriter,
    required SyncDeviceIdService deviceIdService,
  }) : _database = database,
       _outboxWriter = outboxWriter,
       _deviceIdService = deviceIdService;

  final AppDatabase _database;
  final SyncOutboxWriter _outboxWriter;
  final SyncDeviceIdService _deviceIdService;

  Future<String?> getSettingValue(String key) async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(key));
    return (await query.getSingleOrNull())?.value;
  }

  Future<void> setSettingValue(String key, String value) async {
    final deviceId = await _deviceIdService.getOrCreateDeviceId();

    await _database.transaction(() async {
      final existingQuery = _database.select(_database.appSettings)
        ..where((setting) => setting.key.equals(key));
      final existing = await existingQuery.getSingleOrNull();

      final int previousVersion;
      final String remoteId;
      final DateTime createdAt;

      if (existing != null) {
        previousVersion = existing.version;
        remoteId = existing.remoteId;
        createdAt = existing.createdAt;
      } else {
        previousVersion = 0;
        remoteId = const Uuid().v4();
        createdAt = DateTime.now().toUtc();
      }

      final now = DateTime.now().toUtc();
      final newVersion = previousVersion + 1;

      final updatedRow = AppSetting(
        key: key,
        value: value,
        remoteId: remoteId,
        userId: null,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: createdAt,
        updatedAt: now,
        deletedAt: null,
        version: newVersion,
        lastSyncedAt: null,
        sourceDeviceId: deviceId,
      );

      // 1. Update/insert settings locally
      await _database.into(_database.appSettings).insertOnConflictUpdate(updatedRow);

      // 2. Enqueue to outbox upsert atomically in same transaction
      const mapper = SettingsSyncMapper();
      final payload = mapper.toPayload(updatedRow);

      await _outboxWriter.enqueueUpsert(
        tableName: SyncTableNames.appSettings,
        recordRemoteId: remoteId,
        payloadJson: payload,
        baseVersion: previousVersion,
      );
    });
  }

  Future<void> clearSettingValue(String key) async {
    final deviceId = await _deviceIdService.getOrCreateDeviceId();

    await _database.transaction(() async {
      final existingQuery = _database.select(_database.appSettings)
        ..where((setting) => setting.key.equals(key));
      final existing = await existingQuery.getSingleOrNull();
      if (existing == null) return;

      final now = DateTime.now().toUtc();
      final newVersion = existing.version + 1;

      final updatedRow = AppSetting(
        key: key,
        value: existing.value,
        remoteId: existing.remoteId,
        userId: existing.userId,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: existing.createdAt,
        updatedAt: now,
        deletedAt: now, // Soft delete
        version: newVersion,
        lastSyncedAt: null,
        sourceDeviceId: deviceId,
      );

      // 1. Update settings locally
      await _database.into(_database.appSettings).insertOnConflictUpdate(updatedRow);

      // 2. Enqueue outbox upsert for the soft delete
      const mapper = SettingsSyncMapper();
      final payload = mapper.toPayload(updatedRow);

      await _outboxWriter.enqueueUpsert(
        tableName: SyncTableNames.appSettings,
        recordRemoteId: existing.remoteId,
        payloadJson: payload,
        baseVersion: existing.version,
      );
    });
  }
}
