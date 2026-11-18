import 'dart:convert';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/features/settings/data/sync/settings_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/daily_amal_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/dhikr_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/reading_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/reflection_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/tracker_sync_mapper.dart';
import '../../../src/features/prayer/data/sync/prayer_sync_mapper.dart';
import '../../../src/features/prayer/data/sync/kaza_sync_mapper.dart';
import '../../../src/features/dua/data/sync/dua_user_state_sync_mapper.dart';
import '../../../src/features/reminders/data/sync/reminder_sync_mapper.dart';
import '../domain/item_metadata_sync.dart';
import '../domain/sync_enums.dart';
import '../domain/sync_pull_models.dart';
import '../domain/sync_table_names.dart';

final class BootstrapRestoreTableMapper {
  const BootstrapRestoreTableMapper();

  static const _settingsMapper = SettingsSyncMapper();
  static const _trackerMapper = TrackerSyncMapper();
  static const _dailyAmalMapper = DailyAmalSyncMapper();
  static const _dhikrMapper = DhikrSyncMapper();
  static const _readingMapper = ReadingSyncMapper();
  static const _reflectionMapper = ReflectionSyncMapper();
  static const _prayerMapper = PrayerSyncMapper();
  static const _kazaMapper = KazaSyncMapper();
  static const _duaUserStateMapper = DuaUserStateSyncMapper();
  static const _reminderMapper = ReminderSyncMapper();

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

  SyncPullChange dhikrItemChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return trackerItemChange(
      row,
      authenticatedUserId: authenticatedUserId,
      deviceId: deviceId,
      tableName: SyncTableNames.dhikrItems,
    );
  }

  List<SyncPullChange> dhikrLogChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        dhikrLogChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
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

  List<SyncPullChange> readingLogChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        readingLogChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> reflectionLogChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        reflectionLogChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> duaUserStateChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        duaUserStateChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> dailyAmalLogChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        dailyAmalLogChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> prayerLogChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        prayerLogChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> kazaTrackerChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        kazaTrackerChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> kazaLogChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        kazaLogChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> reminderCategoryChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        reminderCategoryChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
        ),
    ];
  }

  List<SyncPullChange> reminderRuleChanges(
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    return [
      for (final row in rows)
        reminderRuleChange(
          row,
          authenticatedUserId: authenticatedUserId,
          deviceId: deviceId,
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
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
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
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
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
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    // The metadata as the server row carries it (metadata_json, or where
    // older builds put it): the applier reads and merges it with
    // ItemMetadataSync (CLAUDE.md section 82).
    payload['metadata_json'] = ItemMetadataSync.decode(row['metadata_json']);
    payload['schedule_json'] = ItemMetadataSync.decode(row['schedule_json']);
    for (final key
        in ItemMetadataSync.copiedColumns[tableName] ?? const <String>[]) {
      payload[key] = row[key];
    }
    return _changeFromRow(
      tableName: tableName,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange dailyAmalLogChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final trackerItemRemoteId = _trackerItemRemoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _dailyAmalMapper.toPayload(
      DailyAmalLog(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        trackerItemId: trackerItemRemoteId,
        logDate: _requiredDate(row, 'local_date'),
        completedValue: _doubleValue(row, 'completed_value'),
        loggedAt: _optionalDate(row, 'logged_at'),
        completedAt: _optionalDate(row, 'completed_at'),
        isCompleted: _boolValue(row, 'is_completed') ?? false,
        note: _stringValue(row, 'note'),
        syncStatus: SyncRecordStatuses.synced,
        createdAt: _requiredDate(row, 'created_at'),
        updatedAt: _requiredDate(row, 'updated_at'),
        deletedAt: deletedAt,
        version: _requiredVersion(row),
        lastSyncedAt: lastSyncedAt,
        sourceDeviceId: _sourceDeviceId(row, deviceId),
      ),
      trackerItemRemoteId: trackerItemRemoteId,
    );
    _writeOptionalDate(payload, 'last_synced_at', lastSyncedAt);
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.dailyAmalLogs,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange dhikrLogChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final trackerItemRemoteId = _trackerItemRemoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _dhikrMapper.toPayload(
      DhikrLog(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        trackerItemId: trackerItemRemoteId,
        logDate: _requiredDate(
          row,
          row.containsKey('local_date') ? 'local_date' : 'log_date',
        ),
        loggedAt: _optionalDate(row, 'logged_at'),
        completedAt: _optionalDate(row, 'completed_at'),
        targetCount: _intValue(row, 'target_count'),
        completedCount:
            _intValue(row, 'completed_count') ??
            _intValue(row, 'current_count') ??
            0,
        sessionCount: _intValue(row, 'session_count') ?? 0,
        note: _stringValue(row, 'note'),
        syncStatus: SyncRecordStatuses.synced,
        createdAt: _requiredDate(row, 'created_at'),
        updatedAt: _requiredDate(row, 'updated_at'),
        deletedAt: deletedAt,
        version: _requiredVersion(row),
        lastSyncedAt: lastSyncedAt,
        sourceDeviceId: _sourceDeviceId(row, deviceId),
      ),
      trackerItemRemoteId: trackerItemRemoteId,
    );
    _writeOptionalDate(payload, 'last_synced_at', lastSyncedAt);
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.dhikrLogs,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange reflectionLogChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _reflectionMapper.toPayload(
      GunahLog(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        trackerItemId:
            _stringValue(
              _mapValue(row['metadata_json']),
              'tracker_item_remote_id',
            ) ??
            _stringValue(
              _mapValue(row['metadata_json']),
              'tracker_item_local_id',
            ) ??
            remoteId,
        logDate: _requiredDate(row, 'local_date'),
        loggedAt: _optionalDate(_mapValue(row['metadata_json']), 'logged_at'),
        completedAt: _optionalDate(
          _mapValue(row['metadata_json']),
          'completed_at',
        ),
        status:
            _stringValue(_mapValue(row['metadata_json']), 'status') ??
            GunahStatus.needsReflection.value,
        resistanceCount: _intValue(
          _mapValue(row['metadata_json']),
          'resistance_count',
        ),
        note:
            _stringValue(_mapValue(row['metadata_json']), 'note') ??
            _stringValue(row, 'content'),
        isPrivate: _boolValue(row, 'is_private') ?? true,
        syncStatus: SyncRecordStatuses.synced,
        createdAt: _requiredDate(row, 'created_at'),
        updatedAt: _requiredDate(row, 'updated_at'),
        deletedAt: deletedAt,
        version: _requiredVersion(row),
        lastSyncedAt: lastSyncedAt,
        sourceDeviceId: _sourceDeviceId(row, deviceId),
        reflectionType:
            _stringValue(_mapValue(row['metadata_json']), 'reflection_type') ??
            'daily_reflection',
        mood: _stringValue(_mapValue(row['metadata_json']), 'mood'),
        shortNote: _stringValue(_mapValue(row['metadata_json']), 'short_note'),
        tomorrowIntention: _stringValue(
          _mapValue(row['metadata_json']),
          'tomorrow_intention',
        ),
        mistakeType: _stringValue(
          _mapValue(row['metadata_json']),
          'mistake_type',
        ),
        mistakeText: _stringValue(
          _mapValue(row['metadata_json']),
          'mistake_text',
        ),
        correctionActionType: _stringValue(
          _mapValue(row['metadata_json']),
          'correction_action_type',
        ),
        correctionActionText: _stringValue(
          _mapValue(row['metadata_json']),
          'correction_action_text',
        ),
        correctionStatus: _stringValue(
          _mapValue(row['metadata_json']),
          'correction_status',
        ),
        correctionTarget: _intValue(
          _mapValue(row['metadata_json']),
          'correction_target',
        ),
        correctionCompletedCount: _intValue(
          _mapValue(row['metadata_json']),
          'correction_completed_count',
        ),
        correctionCompletedAt: _optionalDate(
          _mapValue(row['metadata_json']),
          'correction_completed_at',
        ),
        triggerReason: _stringValue(
          _mapValue(row['metadata_json']),
          'trigger_reason',
        ),
        preventionPlan: _stringValue(
          _mapValue(row['metadata_json']),
          'prevention_plan',
        ),
        extraPrivateNote: _stringValue(
          _mapValue(row['metadata_json']),
          'extra_private_note',
        ),
      ),
      trackerItemRemoteId: _stringValue(
        _mapValue(row['metadata_json']),
        'tracker_item_remote_id',
      ),
    );
    _writeOptionalDate(payload, 'last_synced_at', lastSyncedAt);
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.reflectionLogs,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange readingLogChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final trackerItemRemoteId = _trackerItemRemoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _readingMapper.toPayload(
      ReadingLog(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        trackerItemId: trackerItemRemoteId,
        logDate: _requiredDate(
          row,
          row.containsKey('local_date') ? 'local_date' : 'log_date',
        ),
        loggedAt: _optionalDate(row, 'logged_at'),
        completedAt: _optionalDate(row, 'completed_at'),
        readingType: _stringValue(row, 'reading_type') ?? 'custom',
        targetValue: _doubleValue(row, 'target_value'),
        completedValue: _doubleValue(row, 'completed_value') ?? 0,
        unit: _stringValue(row, 'unit') ?? 'custom',
        sourceName: _stringValue(row, 'source_name'),
        startReference: _stringValue(row, 'start_reference'),
        endReference: _stringValue(row, 'end_reference'),
        durationMinutes: _intValue(row, 'duration_minutes'),
        note: _stringValue(row, 'note'),
        syncStatus: SyncRecordStatuses.synced,
        createdAt: _requiredDate(row, 'created_at'),
        updatedAt: _requiredDate(row, 'updated_at'),
        deletedAt: deletedAt,
        version: _requiredVersion(row),
        lastSyncedAt: lastSyncedAt,
        sourceDeviceId: _sourceDeviceId(row, deviceId),
      ),
      trackerItemRemoteId: trackerItemRemoteId,
    );
    _writeOptionalDate(payload, 'last_synced_at', lastSyncedAt);
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.readingLogs,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange prayerLogChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _prayerMapper.toPayload(
      PrayerLog(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        prayerDate: _requiredDate(row, 'local_date'),
        prayerName: _requiredString(row, 'prayer_key'),
        fardRakat: _intValue(row, 'fard_rakat') ?? 0,
        fardStatus: _requiredString(row, 'fard_status'),
        punctualityStatus: _requiredString(row, 'punctuality_status'),
        jamaatStatus: _requiredString(row, 'jamaat_status'),
        sunnahBeforeRakat: _intValue(row, 'sunnah_before_rakat') ?? 0,
        sunnahBeforeStatus: _requiredString(row, 'sunnah_before_status'),
        sunnahAfterRakat: _intValue(row, 'sunnah_after_rakat') ?? 0,
        sunnahAfterStatus: _requiredString(row, 'sunnah_after_status'),
        witrRakat: _intValue(row, 'witr_rakat') ?? 0,
        witrStatus: _requiredString(row, 'witr_status'),
        isJumuah: _boolValue(row, 'is_jumuah') ?? false,
        jumuahStatus: _requiredString(row, 'jumuah_status'),
        isArchived: _boolValue(row, 'is_archived') ?? false,
        note: _stringValue(row, 'note'),
        loggedAt: _optionalDate(row, 'logged_at'),
        completedAt: _optionalDate(row, 'completed_at'),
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
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.prayerLogs,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange kazaTrackerChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _kazaMapper.trackerToPayload(
      KazaTracker(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        prayerName: _requiredString(row, 'prayer_name'),
        pendingCount: _intValue(row, 'pending_count') ?? 0,
        completedCount: _intValue(row, 'completed_count') ?? 0,
        dailyTarget: _intValue(row, 'daily_target') ?? 0,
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
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.kazaTrackers,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange kazaLogChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _kazaMapper.logToPayload(
      KazaLog(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        prayerName: _requiredString(row, 'prayer_name'),
        logDate: _requiredDate(row, 'log_date'),
        count: _intValue(row, 'count') ?? 1,
        note: _stringValue(row, 'note'),
        loggedAt: _optionalDate(row, 'logged_at'),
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
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.kazaLogs,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange reminderCategoryChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _reminderMapper.categoryToPayload(
      ReminderCategory(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        name: _requiredString(row, 'name'),
        iconKey: _stringValue(row, 'icon_key'),
        colorToken: _stringValue(row, 'color_token'),
        isDefault: _boolValue(row, 'is_default') ?? false,
        sortOrder: _intValue(row, 'sort_order') ?? 0,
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
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.reminderCategories,
      row: row,
      remoteId: remoteId,
      deletedAt: deletedAt,
      payload: payload,
    );
  }

  SyncPullChange reminderRuleChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _remoteId(row);
    final categoryRemoteId = _optionalUuidFirstString(row, const [
      'category_remote_id',
      'reminder_category_remote_id',
      'category_id',
    ]);
    final userId = _safeUserId(row, authenticatedUserId);
    final deletedAt = _optionalDate(row, 'deleted_at');
    final lastSyncedAt = _optionalDate(row, 'last_synced_at');
    final payload = _reminderMapper.ruleToPayload(
      ReminderRule(
        id: remoteId,
        remoteId: remoteId,
        userId: userId,
        targetType: _requiredString(row, 'target_type'),
        targetId: _requiredString(row, 'target_id'),
        title: _requiredString(row, 'title'),
        titleKey: _stringValue(row, 'title_key'),
        descriptionKey: _stringValue(row, 'description_key'),
        isCore: _boolValue(row, 'is_core') ?? false,
        canDisable: _boolValue(row, 'can_disable') ?? true,
        missionType: _stringValue(row, 'mission_type'),
        missionTarget: _intValue(row, 'mission_target'),
        missionDhikrText: _stringValue(row, 'mission_dhikr_text'),
        deliveryMode:
            _stringValue(row, 'delivery_mode') ?? DeliveryMode.gentleBeep.value,
        prayerName: _stringValue(row, 'prayer_name'),
        fixedTimeMinutes: _intValue(row, 'fixed_time_minutes'),
        offsetMinutes: _intValue(row, 'offset_minutes'),
        repeatDays: _stringValue(row, 'repeat_days'),
        snoozePolicy:
            _stringValue(row, 'snooze_policy') ?? SnoozePolicy.disabled.value,
        vibrationEnabled: _boolValue(row, 'vibration_enabled') ?? true,
        soundKey: _stringValue(row, 'sound_key'),
        scheduleType:
            _stringValue(row, 'schedule_type') ??
            ReminderScheduleType.fixedTime.value,
        hour: _intValue(row, 'hour'),
        minute: _intValue(row, 'minute'),
        daysOfWeek: _stringValue(row, 'days_of_week'),
        anchorPrayer: _stringValue(row, 'anchor_prayer'),
        anchorOffset: _intValue(row, 'anchor_offset'),
        tone: _stringValue(row, 'tone') ?? ReminderTone.defaultTone.value,
        isEnabled: _boolValue(row, 'is_enabled') ?? true,
        syncStatus: SyncRecordStatuses.synced,
        note: _stringValue(row, 'note'),
        categoryId: categoryRemoteId,
        createdAt: _requiredDate(row, 'created_at'),
        updatedAt: _requiredDate(row, 'updated_at'),
        deletedAt: deletedAt,
        version: _requiredVersion(row),
        lastSyncedAt: lastSyncedAt,
        sourceDeviceId: _sourceDeviceId(row, deviceId),
      ),
      categoryRemoteId: categoryRemoteId,
    );
    if (categoryRemoteId != null) {
      payload['reminder_category_remote_id'] = categoryRemoteId;
    }
    _writeOptionalDate(payload, 'last_synced_at', lastSyncedAt);
    payload['user_id'] = userId;
    payload['source_device_id'] = _sourceDeviceId(row, deviceId);
    return _changeFromRow(
      tableName: SyncTableNames.reminderRules,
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

  String _trackerItemRemoteId(Map<String, dynamic> row) {
    return _requiredUuid(
      _requiredFirstString(row, const [
        'dhikr_item_remote_id',
        'dhikr_item_id',
        'tracker_item_remote_id',
        'tracker_item_id',
      ]),
      'tracker_item_remote_id',
      row,
    );
  }

  String? _optionalUuidFirstString(
    Map<String, dynamic> row,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = _stringValue(row, key);
      if (value != null) {
        return _requiredUuid(value, key, row);
      }
    }
    return null;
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

  /// Day planner rows (life_categories, plan_blocks, block_day_statuses):
  /// the server row is passed on as the payload, with `remote_id` added;
  /// `PlannerRemoteWriter` reads it the same way as a pulled row.
  List<SyncPullChange> plannerChanges(
    String tableName,
    List<Map<String, dynamic>> rows, {
    required String authenticatedUserId,
  }) {
    return [
      for (final row in rows)
        plannerChange(
          tableName,
          row,
          authenticatedUserId: authenticatedUserId,
        ),
    ];
  }

  SyncPullChange plannerChange(
    String tableName,
    Map<String, dynamic> row, {
    required String authenticatedUserId,
  }) {
    final remoteId = _requiredString(row, 'id');
    final userId = _requiredString(row, 'user_id');
    if (userId != authenticatedUserId) {
      throw ArgumentError.value(
        userId,
        'user_id',
        'Does not match authenticated user.',
      );
    }
    final deletedAt = _optionalDate(row, 'deleted_at');
    return SyncPullChange(
      tableName: tableName,
      remoteId: remoteId,
      operation: deletedAt != null
          ? SyncOperationType.delete
          : SyncOperationType.upsert,
      serverVersion: _requiredInt(row, 'server_version'),
      version: _requiredInt(row, 'version'),
      deletedAt: deletedAt,
      payload: {...row, 'remote_id': remoteId},
    );
  }

  SyncPullChange duaUserStateChange(
    Map<String, dynamic> row, {
    required String authenticatedUserId,
    required String deviceId,
  }) {
    final remoteId = _requiredString(row, 'id');
    final userId = _requiredString(row, 'user_id');
    if (userId != authenticatedUserId) {
      throw ArgumentError.value(
        userId,
        'user_id',
        'Does not match authenticated user.',
      );
    }

    final createdAt = _requiredDate(row, 'created_at');
    final updatedAt = _requiredDate(row, 'updated_at');
    final deletedAt = _optionalDate(row, 'deleted_at');
    final version = _requiredInt(row, 'version');
    final serverVersion = _requiredInt(row, 'server_version');
    final sourceDeviceId = row['source_device_id'] as String?;

    final duaId = _requiredString(row, 'dua_id');
    final isFavorite = _boolValue(row, 'is_favorite') ?? false;
    final personalNote = row['personal_note'] as String?;

    final payload = _duaUserStateMapper.toPayload(
      DuaUserState(
        id: '', // Will be assigned by local applier if inserted
        remoteId: remoteId,
        userId: userId,
        duaId: duaId,
        isFavorite: isFavorite,
        personalNote: personalNote,
        syncStatus: SyncRecordStatuses.synced,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
        version: version,
        lastSyncedAt: null,
        sourceDeviceId: sourceDeviceId,
      ),
    );

    return SyncPullChange(
      tableName: SyncTableNames.duaUserStates,
      remoteId: remoteId,
      operation: deletedAt != null
          ? SyncOperationType.delete
          : SyncOperationType.upsert,
      serverVersion: serverVersion,
      version: version,
      deletedAt: deletedAt,
      payload: payload,
    );
  }
}

Map<String, dynamic> _mapValue(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return const <String, dynamic>{};
}

final _uuidRegex = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);
