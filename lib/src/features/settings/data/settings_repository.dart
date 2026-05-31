import 'package:drift/drift.dart';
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
    final query = _database.select(
      _database.appSettings,
    )..where((setting) => setting.key.equals(key) & setting.deletedAt.isNull());
    return (await query.getSingleOrNull())?.value;
  }

  Future<Map<String, String>> getAllSettingValues() async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.deletedAt.isNull());
    final rows = await query.get();
    return {for (final row in rows) row.key: row.value};
  }

  Future<void> setSettingValue(String key, String value) {
    return setSettingValuesAtomic({key: value});
  }

  Future<void> setSettingValuesAtomic(Map<String, String> values) {
    return updateSettingValuesAtomic(setValues: values);
  }

  Future<void> clearSettingValue(String key) {
    return clearSettingValuesAtomic([key]);
  }

  Future<void> clearSettingValuesAtomic(Iterable<String> keys) {
    return updateSettingValuesAtomic(clearKeys: keys);
  }

  Future<void> updateSettingValuesAtomic({
    Map<String, String> setValues = const {},
    Iterable<String> clearKeys = const [],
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

    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    const mapper = SettingsSyncMapper();

    await _database.transaction(() async {
      for (final entry in setValues.entries) {
        final updatedRow = await _upsertSettingRow(
          key: entry.key,
          value: entry.value,
          deviceId: deviceId,
        );

        await _outboxWriter.enqueueUpsert(
          tableName: SyncTableNames.appSettings,
          recordRemoteId: updatedRow.row.remoteId,
          payloadJson: mapper.toPayload(updatedRow.row),
          baseVersion: updatedRow.baseVersion,
        );
      }

      for (final key in clearKeySet) {
        final updatedRow = await _softDeleteSettingRow(
          key: key,
          deviceId: deviceId,
        );
        if (updatedRow == null) continue;

        await _outboxWriter.enqueueDelete(
          tableName: SyncTableNames.appSettings,
          recordRemoteId: updatedRow.row.remoteId,
          payloadJson: mapper.toPayload(updatedRow.row),
          baseVersion: updatedRow.baseVersion,
        );
      }
    });
  }

  Future<_UpdatedSettingRow> _upsertSettingRow({
    required String key,
    required String value,
    required String deviceId,
  }) async {
    final existingQuery = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(key));
    final existing = await existingQuery.getSingleOrNull();

    final previousVersion = existing?.version ?? 0;
    final now = DateTime.now().toUtc();
    final updatedRow = AppSetting(
      key: key,
      value: value,
      remoteId: existing?.remoteId ?? const Uuid().v4(),
      userId: existing?.userId,
      syncStatus: SyncRecordStatuses.pending,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      deletedAt: null,
      version: previousVersion + 1,
      lastSyncedAt: null,
      sourceDeviceId: deviceId,
    );

    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(updatedRow);

    return _UpdatedSettingRow(row: updatedRow, baseVersion: previousVersion);
  }

  Future<_UpdatedSettingRow?> _softDeleteSettingRow({
    required String key,
    required String deviceId,
  }) async {
    final existingQuery = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(key));
    final existing = await existingQuery.getSingleOrNull();
    if (existing == null) return null;

    final now = DateTime.now().toUtc();
    final updatedRow = AppSetting(
      key: key,
      value: existing.value,
      remoteId: existing.remoteId,
      userId: existing.userId,
      syncStatus: SyncRecordStatuses.pending,
      createdAt: existing.createdAt,
      updatedAt: now,
      deletedAt: now,
      version: existing.version + 1,
      lastSyncedAt: null,
      sourceDeviceId: deviceId,
    );

    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(updatedRow);

    return _UpdatedSettingRow(row: updatedRow, baseVersion: existing.version);
  }
}

class _UpdatedSettingRow {
  const _UpdatedSettingRow({required this.row, required this.baseVersion});

  final AppSetting row;
  final int baseVersion;
}
