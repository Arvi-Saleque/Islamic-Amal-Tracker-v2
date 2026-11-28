import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/item_metadata_sync.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_date_utils.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class DhikrSyncMapper implements SyncPayloadMapper<DhikrLog> {
  const DhikrSyncMapper();

  @override
  Map<String, dynamic> toPayload(DhikrLog row, {String? trackerItemRemoteId}) {
    final remoteTrackerItemId = _requiredRemoteId(
      trackerItemRemoteId,
      'trackerItemRemoteId',
    );
    final localDate = syncDateOnly(row.logDate);
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      // Dhikr items are pushed to the cloud dhikr_items table.
      // Do not put the dhikr item remote ID into tracker_item_id,
      // because dhikr_logs.tracker_item_id references cloud tracker_items.id.
      'tracker_item_id': null,
      'tracker_item_local_id': row.trackerItemId,

      // Required by the remote dhikr_logs schema.
      // Do not use this as the FK. The FK-safe dhikr parent is dhikr_item_id.
      'tracker_item_remote_id': remoteTrackerItemId,

      // This is the actual remote dhikr parent.
      'dhikr_item_id': remoteTrackerItemId,
      'dhikr_item_local_id': row.trackerItemId,
      'dhikr_item_remote_id': remoteTrackerItemId,

      'local_date': localDate,
      'log_date': localDate,
      'logged_at': row.loggedAt?.toUtc().toIso8601String(),
      'completed_at': row.completedAt?.toUtc().toIso8601String(),
      'target_count': row.targetCount,
      'count': row.completedCount,
      'completed_count': row.completedCount,
      'session_count': row.sessionCount,
      'session_counts_json': row.sessionCountsJson,
      'note': row.note,
    };
  }

  DhikrLogsCompanion payloadToCompanion(
    Map<String, dynamic> payload, {
    required String trackerItemLocalId,
  }) {
    final remoteId = _requiredString(payload, 'remote_id');
    final logDate = _localDateValue(
      payload,
      payload.containsKey('local_date') ? 'local_date' : 'log_date',
    );
    final completedCount =
        _intValue(payload, 'count') ??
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
      sessionCountsJson: Value(_stringValue(payload, 'session_counts_json')),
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
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'section': row.section,
      'category_id': categoryRemoteId ?? row.categoryId,
      'category_local_id': row.categoryId,
      'category_remote_id': categoryRemoteId,
      'title': row.title,
      'description': row.description,
      'tracker_type': row.trackerType,
      'target_count': row.targetValue?.toInt(),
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
      'arabic_text': _extractMetadata(row.metadataJson, 'arabic_text'),
      'translation': _extractMetadata(row.metadataJson, 'translation'),
      'transliteration': _extractMetadata(row.metadataJson, 'transliteration'),
      'schedule_json': _decodeSchedule(row.metadataJson),
      // The whole metadata (per-time targets, routine order, ...); before
      // 2026-11-17 only the three columns above reached the server.
      'metadata_json': ItemMetadataSync.forPush(row.metadataJson),
    };
  }

  String? _extractMetadata(String? jsonString, String key) {
    if (jsonString == null || jsonString.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
      return decoded[key] as String?;
    } catch (_) {
      return null;
    }
  }

  dynamic _decodeSchedule(String? jsonString) {
    if (jsonString == null || jsonString.trim().isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
      return decoded['schedule_json'] ?? <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }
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

DateTime _localDateValue(Map<String, dynamic> payload, String key) {
  final value = payload[key];
  if (value == null) {
    throw FormatException('Dhikr log payload requires "$key".', payload);
  }
  if (value is DateTime) {
    return DateTime(value.year, value.month, value.day);
  }
  if (value is String && value.trim().isNotEmpty) {
    return parseLocalDateOnly(value);
  }
  throw FormatException(
    'Dhikr log payload field "$key" must be a valid date string.',
    payload,
  );
}

DateTime? _optionalDate(Map<String, dynamic> payload, String key) {
  final value = payload[key];
  if (value == null) return null;
  if (value is DateTime) return value.toUtc();
  if (value is String && value.trim().isNotEmpty) {
    final trimmed = value.trim();
    final dateValueStr = trimmed.length == 10
        ? '${trimmed}T00:00:00.000Z'
        : trimmed;
    final parsed = DateTime.tryParse(dateValueStr);
    if (parsed != null) return parsed.toUtc();
  }
  throw FormatException(
    'Dhikr log payload field "$key" must be an ISO timestamp.',
    payload,
  );
}
