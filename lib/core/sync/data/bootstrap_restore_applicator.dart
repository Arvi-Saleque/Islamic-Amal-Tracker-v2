import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_metadata_dao.dart';
import '../../../src/features/settings/data/sync/settings_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/tracker_sync_mapper.dart';
import '../../restore/domain/bootstrap_restore_models.dart';
import '../domain/sync_enums.dart';
import '../domain/sync_pull_models.dart';
import '../domain/sync_table_names.dart';
import 'phase7_sync_remote_applier.dart';

final bootstrapRestoreApplicatorProvider = Provider<BootstrapRestoreApplicator>(
  (ref) {
    final database = ref.watch(appDatabaseProvider);
    return BootstrapRestoreApplicator(database: database);
  },
);

final class BootstrapRestoreApplicator {
  BootstrapRestoreApplicator({
    required AppDatabase database,
    SyncMetadataDao? metadataDao,
    Phase7SyncRemoteApplier? remoteApplier,
    DateTime Function()? clock,
  }) : _database = database,
       _metadataDao = metadataDao ?? SyncMetadataDao(database),
       _remoteApplier = remoteApplier ?? Phase7SyncRemoteApplier(database),
       _clock = clock ?? _utcNow;

  final AppDatabase _database;
  final SyncMetadataDao _metadataDao;
  final Phase7SyncRemoteApplier _remoteApplier;
  final DateTime Function() _clock;

  static const _settingsMapper = SettingsSyncMapper();
  static const _trackerMapper = TrackerSyncMapper();

  Future<void> applyBootstrapRestore({
    required BootstrapRestoreResponse response,
    required String userId,
    required String deviceId,
    required bool freshLocalDatabase,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'Must not be empty.');
    }
    if (deviceId.trim().isEmpty) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Must not be empty.');
    }

    final appliedAt = _clock().toUtc();
    try {
      await _database.transaction(() async {
        if (freshLocalDatabase) {
          await _clearSupportedTables();
        }

        await _remoteApplier.applyChanges(
          _appSettingChanges(response.tables.appSettings, userId, deviceId),
          lastSyncedAt: appliedAt,
        );
        await _remoteApplier.applyChanges(
          _trackerCategoryChanges(
            response.tables.trackerCategories,
            userId,
            deviceId,
          ),
          lastSyncedAt: appliedAt,
        );
        await _remoteApplier.applyChanges(
          _trackerItemChanges(response.tables.trackerItems, userId, deviceId),
          lastSyncedAt: appliedAt,
        );

        await _writeRestoreMetadata(
          userId: userId,
          deviceId: deviceId,
          serverCursor: response.serverCursor,
          restoredAt: appliedAt,
        );
      });
    } on BootstrapRestoreApplyException {
      rethrow;
    } on Object catch (error, stackTrace) {
      throw BootstrapRestoreApplyException(
        'Failed to apply bootstrap restore locally.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _clearSupportedTables() async {
    await _database.delete(_database.trackerItems).go();
    await _database.delete(_database.trackerCategories).go();
  }

  List<SyncPullChange> _appSettingChanges(
    List<Map<String, dynamic>> rows,
    String userId,
    String deviceId,
  ) {
    return [
      for (final row in rows)
        _changeFromRow(
          tableName: SyncTableNames.appSettings,
          row: row,
          payload: _settingsMapper.toPayload(
            AppSetting(
              key: _requiredString(row, 'key'),
              remoteId: _remoteId(row),
              userId: userId,
              value: _stringValue(row, 'value') ?? '',
              syncStatus: SyncRecordStatuses.synced,
              createdAt: _requiredDate(row, 'created_at'),
              updatedAt: _requiredDate(row, 'updated_at'),
              deletedAt: _optionalDate(row, 'deleted_at'),
              version: _requiredInt(row, 'version'),
              sourceDeviceId: _stringValue(row, 'source_device_id') ?? deviceId,
            ),
          ),
        ),
    ];
  }

  List<SyncPullChange> _trackerCategoryChanges(
    List<Map<String, dynamic>> rows,
    String userId,
    String deviceId,
  ) {
    return [
      for (final row in rows)
        _changeFromRow(
          tableName: SyncTableNames.trackerCategories,
          row: row,
          payload: _trackerMapper.categoryToPayload(
            TrackerCategory(
              id: _remoteId(row),
              remoteId: _remoteId(row),
              userId: userId,
              section: _stringValue(row, 'section') ?? 'daily_amal',
              name: _requiredString(row, 'name'),
              description: _stringValue(row, 'description'),
              iconKey: _stringValue(row, 'icon_key') ?? 'category',
              colorToken:
                  _stringValue(row, 'color_token') ??
                  _stringValue(row, 'color_key') ??
                  'amal',
              sortOrder: _intValue(row, 'sort_order') ?? 0,
              isDefault: _boolValue(row, 'is_default') ?? false,
              isArchived:
                  _optionalDate(row, 'deleted_at') != null ||
                  (_boolValue(row, 'is_archived') ?? false),
              syncStatus: SyncRecordStatuses.synced,
              createdAt: _requiredDate(row, 'created_at'),
              updatedAt: _requiredDate(row, 'updated_at'),
              deletedAt: _optionalDate(row, 'deleted_at'),
              version: _requiredInt(row, 'version'),
              sourceDeviceId: _stringValue(row, 'source_device_id') ?? deviceId,
            ),
          ),
        ),
    ];
  }

  List<SyncPullChange> _trackerItemChanges(
    List<Map<String, dynamic>> rows,
    String userId,
    String deviceId,
  ) {
    return [
      for (final row in rows)
        _changeFromRow(
          tableName: SyncTableNames.trackerItems,
          row: row,
          payload: _trackerMapper.itemToPayload(
            TrackerItem(
              id: _remoteId(row),
              remoteId: _remoteId(row),
              userId: userId,
              section: _stringValue(row, 'section') ?? 'daily_amal',
              categoryId: _categoryReference(row),
              title: _requiredString(row, 'title'),
              description: _stringValue(row, 'description'),
              trackerType:
                  _stringValue(row, 'tracker_type') ??
                  _stringValue(row, 'tracking_type') ??
                  'boolean',
              targetValue: _doubleValue(row, 'target_value'),
              unit: _stringValue(row, 'unit'),
              iconKey: _stringValue(row, 'icon_key') ?? 'checklist',
              colorToken: _stringValue(row, 'color_token') ?? 'amal',
              sortOrder: _intValue(row, 'sort_order') ?? 0,
              isDefault: _boolValue(row, 'is_default') ?? false,
              isFavorite: _boolValue(row, 'is_favorite') ?? false,
              isArchived:
                  _optionalDate(row, 'deleted_at') != null ||
                  (_boolValue(row, 'is_archived') ?? false) ||
                  (_boolValue(row, 'is_active') == false),
              reminderEnabled: _boolValue(row, 'reminder_enabled') ?? false,
              routineSlot: _stringValue(row, 'routine_slot'),
              metadataJson: _metadataJson(row['metadata_json']),
              syncStatus: SyncRecordStatuses.synced,
              createdAt: _requiredDate(row, 'created_at'),
              updatedAt: _requiredDate(row, 'updated_at'),
              deletedAt: _optionalDate(row, 'deleted_at'),
              version: _requiredInt(row, 'version'),
              sourceDeviceId: _stringValue(row, 'source_device_id') ?? deviceId,
            ),
            categoryRemoteId: _categoryRemoteId(row),
          ),
        ),
    ];
  }

  SyncPullChange _changeFromRow({
    required String tableName,
    required Map<String, dynamic> row,
    required Map<String, dynamic> payload,
  }) {
    final deletedAt = _optionalDate(row, 'deleted_at');
    return SyncPullChange(
      tableName: tableName,
      remoteId: _remoteId(row),
      operation: SyncOperationType.upsert,
      serverVersion: _requiredServerVersion(row),
      version: _requiredInt(row, 'version'),
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  Future<void> _writeRestoreMetadata({
    required String userId,
    required String deviceId,
    required String serverCursor,
    required DateTime restoredAt,
  }) async {
    await _setMetadata(SyncMetadataKeys.currentUserId, userId, restoredAt);

    final existingDeviceId = await _metadataDao.getValue(
      SyncMetadataKeys.deviceId,
    );
    if (existingDeviceId == null || existingDeviceId.trim().isEmpty) {
      await _setMetadata(SyncMetadataKeys.deviceId, deviceId, restoredAt);
    }

    await _setMetadata(
      SyncMetadataKeys.lastPullCursor,
      serverCursor,
      restoredAt,
    );
    await _setMetadata(
      SyncMetadataKeys.lastFullRestoreAt,
      restoredAt.toIso8601String(),
      restoredAt,
    );
    await _setMetadata(
      SyncMetadataKeys.lastSyncSuccessAt,
      restoredAt.toIso8601String(),
      restoredAt,
    );
  }

  Future<void> _setMetadata(String key, String? value, DateTime updatedAt) {
    return _database
        .into(_database.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion.insert(
            key: key,
            value: Value(value),
            updatedAt: Value(updatedAt),
          ),
        );
  }

  String _remoteId(Map<String, dynamic> row) {
    return _requiredFirstString(row, const ['remote_id', 'remoteId', 'id']);
  }

  int _requiredServerVersion(Map<String, dynamic> row) {
    return _requiredFirstInt(row, const ['serverVersion', 'server_version']);
  }

  String _categoryReference(Map<String, dynamic> row) {
    return _requiredFirstString(row, const [
      'category_remote_id',
      'category_id',
      'category_local_id',
    ]);
  }

  String? _categoryRemoteId(Map<String, dynamic> row) {
    return _stringValue(row, 'category_remote_id') ??
        _stringValue(row, 'category_id');
  }

  String _requiredFirstString(Map<String, dynamic> row, List<String> keys) {
    for (final key in keys) {
      final value = _stringValue(row, key);
      if (value != null) return value;
    }
    throw FormatException(
      'Bootstrap restore row requires one of: ${keys.join(', ')}.',
      row,
    );
  }

  int _requiredFirstInt(Map<String, dynamic> row, List<String> keys) {
    for (final key in keys) {
      final value = _intValue(row, key);
      if (value != null) return value;
    }
    throw FormatException(
      'Bootstrap restore row requires one of: ${keys.join(', ')}.',
      row,
    );
  }

  String _requiredString(Map<String, dynamic> row, String key) {
    final value = _stringValue(row, key);
    if (value == null) {
      throw FormatException('Bootstrap restore row requires "$key".', row);
    }
    return value;
  }

  int _requiredInt(Map<String, dynamic> row, String key) {
    final value = _intValue(row, key);
    if (value == null) {
      throw FormatException('Bootstrap restore row requires "$key".', row);
    }
    return value;
  }

  DateTime _requiredDate(Map<String, dynamic> row, String key) {
    final value = _optionalDate(row, key);
    if (value == null) {
      throw FormatException('Bootstrap restore row requires "$key".', row);
    }
    return value;
  }

  String? _stringValue(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return value.toString();
  }

  int? _intValue(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is int) return value;
    if (value is num && value % 1 == 0) return value.toInt();
    return null;
  }

  double? _doubleValue(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return null;
  }

  bool? _boolValue(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is bool) return value;
    return null;
  }

  DateTime? _optionalDate(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is DateTime) return value.toUtc();
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed.toUtc();
    }
    throw FormatException('Bootstrap restore row has invalid "$key".', row);
  }

  String? _metadataJson(Object? value) {
    if (value == null) return null;
    if (value is String) return value;
    return jsonEncode(value);
  }
}

final class BootstrapRestoreApplyException implements Exception {
  const BootstrapRestoreApplyException(
    this.message, {
    this.cause,
    this.stackTrace,
  });

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

DateTime _utcNow() => DateTime.now().toUtc();
