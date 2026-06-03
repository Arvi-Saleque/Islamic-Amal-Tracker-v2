import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class DhikrSyncMapper implements SyncPayloadMapper<DhikrLog> {
  const DhikrSyncMapper();

  @override
  Map<String, dynamic> toPayload(DhikrLog row, {String? trackerItemRemoteId}) {
    final remoteTrackerItemId = _requiredRemoteId(
      trackerItemRemoteId,
      'trackerItemRemoteId',
    );
    final localDate = row.logDate.toIso8601String();
    final isCompleted = _isCompletedCount(
      completedCount: row.completedCount,
      targetCount: row.targetCount,
      completedAt: row.completedAt,
    );
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'tracker_item_id': remoteTrackerItemId,
      'tracker_item_local_id': row.trackerItemId,
      'tracker_item_remote_id': remoteTrackerItemId,
      'dhikr_item_id': remoteTrackerItemId,
      'dhikr_item_local_id': row.trackerItemId,
      'dhikr_item_remote_id': remoteTrackerItemId,
      'local_date': localDate,
      'log_date': localDate,
      'logged_at': row.loggedAt?.toIso8601String(),
      'completed_at': row.completedAt?.toIso8601String(),
      'target_count': row.targetCount,
      'completed_count': row.completedCount,
      'current_count': row.completedCount,
      'session_count': row.sessionCount,
      'is_completed': isCompleted,
      'note': row.note,
    };
  }

  DhikrLogsCompanion payloadToCompanion(
    Map<String, dynamic> payload, {
    required String trackerItemLocalId,
  }) {
    final remoteId = _requiredString(payload, 'remote_id');
    final logDate = _dateValue(
      payload,
      payload.containsKey('local_date') ? 'local_date' : 'log_date',
    );
    final completedCount =
        _intValue(payload, 'completed_count') ??
        _intValue(payload, 'current_count') ??
        0;
    final targetCount = _intValue(payload, 'target_count');

    return DhikrLogsCompanion.insert(
      id: remoteId,
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')),
      trackerItemId: trackerItemLocalId,
      logDate: logDate,
      loggedAt: Value(_optionalDate(payload, 'logged_at')),
      completedAt: Value(_optionalDate(payload, 'completed_at')),
      targetCount: Value(targetCount),
      completedCount: Value(completedCount),
      sessionCount: Value(_intValue(payload, 'session_count') ?? 0),
      note: Value(_stringValue(payload, 'note')),
      createdAt: Value(_dateValue(payload, 'created_at')),
      updatedAt: Value(_dateValue(payload, 'updated_at')),
      deletedAt: Value(_optionalDate(payload, 'deleted_at')),
      version: Value(_intValue(payload, 'version') ?? 1),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')),
    );
  }

  Map<String, dynamic> itemToPayload(
    TrackerItem row, {
    String? categoryRemoteId,
  }) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'section': row.section,
      'category_id': categoryRemoteId ?? row.categoryId,
      'category_local_id': row.categoryId,
      'category_remote_id': categoryRemoteId,
      'title': row.title,
      'description': row.description,
      'tracker_type': row.trackerType,
      'target_value': row.targetValue,
      'unit': row.unit,
      'icon_key': row.iconKey,
      'color_token': row.colorToken,
      'sort_order': row.sortOrder,
      'is_default': row.isDefault,
      'is_favorite': row.isFavorite,
      'is_archived': row.isArchived,
      'reminder_enabled': row.reminderEnabled,
      'routine_slot': row.routineSlot,
      'metadata_json': row.metadataJson,
    };
  }
}

bool _isCompletedCount({
  required int completedCount,
  required int? targetCount,
  required DateTime? completedAt,
}) {
  if (completedAt != null) return true;
  return targetCount != null &&
      targetCount > 0 &&
      completedCount >= targetCount;
}

String _requiredRemoteId(String? value, String fieldName) {
  final normalized = value?.trim();
  if (normalized == null || normalized.isEmpty) {
    throw ArgumentError.value(
      value,
      fieldName,
      'Dhikr log cloud payloads require a stable tracker item remote ID.',
    );
  }
  return normalized;
}

String _requiredString(Map<String, dynamic> payload, String key) {
  final value = _stringValue(payload, key);
  if (value == null) {
    throw FormatException('Dhikr log payload requires "$key".', payload);
  }
  return value;
}

String? _stringValue(Map<String, dynamic> payload, String key) {
  final value = payload[key];
  if (value == null) return null;
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return value.toString();
}

int? _intValue(Map<String, dynamic> payload, String key) {
  final value = payload[key];
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

DateTime _dateValue(Map<String, dynamic> payload, String key) {
  final value = _optionalDate(payload, key);
  if (value == null) {
    throw FormatException('Dhikr log payload requires "$key".', payload);
  }
  return value;
}

DateTime? _optionalDate(Map<String, dynamic> payload, String key) {
  final value = payload[key];
  if (value == null) return null;
  if (value is DateTime) return value.toUtc();
  if (value is String && value.trim().isNotEmpty) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed.toUtc();
  }
  throw FormatException(
    'Dhikr log payload field "$key" must be an ISO timestamp.',
    payload,
  );
}
