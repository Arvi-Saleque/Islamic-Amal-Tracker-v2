import 'dart:convert';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/features/settings/data/sync/settings_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/tracker_sync_mapper.dart';
import '../domain/sync_enums.dart';
import '../domain/sync_pull_models.dart';
import '../domain/sync_table_names.dart';

final class BootstrapRestoreTableMapper {
  const BootstrapRestoreTableMapper();

  static const _settingsMapper = SettingsSyncMapper();
  static const _trackerMapper = TrackerSyncMapper();

  List<SyncPullChange> appSettingChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        appSettingChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> trackerCategoryChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        trackerCategoryChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> trackerItemChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        trackerItemChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> dhikrItemChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        trackerItemChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
          tableName: SyncTableNames.dhikrItems,
        ),
    ];
  }

  List<SyncPullChange> readingItemChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        trackerItemChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
          tableName: SyncTableNames.readingItems,
        ),
    ];
  }

  SyncPullChange appSettingChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _settingsMapper.toPayload(
      AppSetting(
        key: _requiredString(row, 'key'),
        remoteId: remoteId,
        userId: userId,
        value: _stringValue(row, 'value') ?? '',
        syncStatus: SyncRecordStatuses.synced,
        createdAt: _requiredDate(row, 'created_at'),
        updatedAt: _requiredDate(row, 'updated_at'),
        deletedAt: deletedAt,
        version: _requiredVersion(row),
        lastSyncedAt: lastSyncedAt,
        sourceDeviceId: _sourceDeviceId(row, deviceId),
      ),
    );
    _writeOptionalDate(payload, 'last_synced_at', lastSyncedAt);
    return _changeFromRow(
      tableName: SyncTableNames.appSettings,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange trackerCategoryChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _trackerMapper.categoryToPayload(
      TrackerCategory(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        section: _stringValue(row, 'section') ?? TrackerSection.dailyAmal.value,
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
            deletedAt != null || (_boolValue(row, 'is_archived') ?? false),
        syncStatus: SyncRecordStatuses.synced,
        createdAt: _requiredDate(row, 'created_at'),
        updatedAt: _requiredDate(row, 'updated_at'),
        deletedAt: deletedAt,
        version: _requiredVersion(row),
        lastSyncedAt: lastSyncedAt,
        sourceDeviceId: _sourceDeviceId(row, deviceId),
      ),
    );
    _writeOptionalDate(payload, 'last_synced_at', lastSyncedAt);
    return _changeFromRow(
      tableName: SyncTableNames.trackerCategories,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange trackerItemChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
    String tableName = SyncTableNames.trackerItems,
  }) {
    final remoteId = _remoteId(row);
    final categoryRemoteId = _categoryRemoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _trackerMapper.itemToPayload(
      TrackerItem(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        section: _stringValue(row, 'section') ?? TrackerSection.dailyAmal.value,
        categoryId: categoryRemoteId,
        title: _requiredString(row, 'title'),
        description: _stringValue(row, 'description'),
        trackerType:
            _stringValue(row, 'tracker_type') ??
            _stringValue(row, 'tracking_type') ??
            TrackerType.boolean.value,
        targetValue: _doubleValue(row, 'target_value'),
        unit: _stringValue(row, 'unit'),
        iconKey: _stringValue(row, 'icon_key') ?? 'checklist',
        colorToken: _stringValue(row, 'color_token') ?? 'amal',
        sortOrder: _intValue(row, 'sort_order') ?? 0,
        isDefault: _boolValue(row, 'is_default') ?? false,
        isFavorite: _boolValue(row, 'is_favorite') ?? false,
        isArchived:
            deletedAt != null ||
            (_boolValue(row, 'is_archived') ?? false) ||
            (_boolValue(row, 'is_active') == false),
        reminderEnabled: _boolValue(row, 'reminder_enabled') ?? false,
        routineSlot: _stringValue(row, 'routine_slot'),
        metadataJson: _metadataJson(row['metadata_json']),
        syncStatus: SyncRecordStatuses.synced,
        createdAt: _requiredDate(row, 'created_at'),
        updatedAt: _requiredDate(row, 'updated_at'),
        deletedAt: deletedAt,
        version: _requiredVersion(row),
        lastSyncedAt: lastSyncedAt,
        sourceDeviceId: _sourceDeviceId(row, deviceId),
      ),
      categoryRemoteId: categoryRemoteId,
    );
    _writeOptionalDate(payload, 'last_synced_at', lastSyncedAt);
    return _changeFromRow(
      tableName: tableName,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange _changeFromRow({
    required String tableName,
    required Map<String, dynamic> row,
    required String remoteId,
    required DateTime? deletedAt,
    required Map<String, dynamic> payload,
  }) {
    return SyncPullChange(
      tableName: tableName,
      remoteId: remoteId,
      operation: SyncOperationType.upsert,
      serverVersion: _requiredServerVersion(row),
      version: _requiredVersion(row),
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  String _safeUserId(Map<String, dynamic> row, String authenticatedUserId) {
    final userId = _requiredUuid(
      authenticatedUserId,
      'authenticated userId',
      row,
    );
    final rowUserId =
        _stringValue(row, 'user_id') ?? _stringValue(row, 'userId');
    if (rowUserId == null) return userId;
    final normalizedRowUserId = _requiredUuid(rowUserId, 'user_id', row);
    if (normalizedRowUserId != userId) {
      throw FormatException(
        'Bootstrap restore row user_id does not match authenticated user.',
        row,
      );
    }
    return userId;
  }

  String _remoteId(Map<String, dynamic> row) {
    return _requiredUuid(
      _requiredFirstString(row, const ['remote_id', 'remoteId', 'id']),
      'remoteId',
      row,
    );
  }

  String _categoryRemoteId(Map<String, dynamic> row) {
    return _requiredUuid(
      _requiredFirstString(row, const [
        'category_remote_id',
        'category_id',
        'category_local_id',
      ]),
      'category_remote_id',
      row,
    );
  }

  String _sourceDeviceId(Map<String, dynamic> row, String deviceId) {
    final sourceDeviceId = _stringValue(row, 'source_device_id') ?? deviceId;
    return _requiredUuid(sourceDeviceId, 'source_device_id', row);
  }

  int _requiredServerVersion(Map<String, dynamic> row) {
    return _requiredFirstInt(row, const ['serverVersion', 'server_version']);
  }

  int _requiredVersion(Map<String, dynamic> row) {
    return _requiredInt(row, 'version');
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
    if (value == null || value < 1) {
      throw FormatException(
        'Bootstrap restore row requires positive integer "$key".',
        row,
      );
    }
    return value;
  }

  DateTime _requiredDate(Map<String, dynamic> row, String key) {
    final value = _optionalDate(row, key);
    if (value == null) {
      throw FormatException(
        'Bootstrap restore row requires ISO timestamp "$key".',
        row,
      );
    }
    return value;
  }

  DateTime? _optionalDate(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is DateTime) return value.toUtc();
    if (value is String && value.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed.toUtc();
    }
    throw FormatException(
      'Bootstrap restore row field "$key" must be an ISO timestamp.',
      row,
    );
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
    if (value is String && value.trim().isNotEmpty) {
      return int.tryParse(value);
    }
    return null;
  }

  double? _doubleValue(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String && value.trim().isNotEmpty) {
      return double.tryParse(value);
    }
    return null;
  }

  bool? _boolValue(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is bool) return value;
    if (value is String) {
      return switch (value.toLowerCase()) {
        'true' => true,
        'false' => false,
        _ => null,
      };
    }
    return null;
  }

  String? _metadataJson(Object? value) {
    if (value == null) return null;
    if (value is String) return value;
    return jsonEncode(value);
  }

  void _writeOptionalDate(
    Map<String, dynamic> payload,
    String key,
    DateTime? value,
  ) {
    if (value != null) payload[key] = value.toUtc().toIso8601String();
  }

  String _requiredUuid(String value, String fieldName, Object row) {
    final normalized = value.trim().toLowerCase();
    if (!_uuidRegex.hasMatch(normalized)) {
      throw FormatException(
        'Bootstrap restore row requires valid UUID "$fieldName".',
        row,
      );
    }
    return normalized;
  }
}

final _uuidRegex = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);
