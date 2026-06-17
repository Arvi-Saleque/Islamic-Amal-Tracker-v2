import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_date_utils.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class ReadingSyncMapper implements SyncPayloadMapper<ReadingLog> {
  const ReadingSyncMapper();

  @override
  Map<String, dynamic> toPayload(
    ReadingLog row, {
    String? trackerItemRemoteId,
  }) {
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,

      'tracker_item_id': trackerItemRemoteId ?? row.trackerItemId,
      'tracker_item_local_id': row.trackerItemId,
      'tracker_item_remote_id': trackerItemRemoteId,
      'log_date': syncDateOnly(row.logDate),
      'logged_at': row.loggedAt?.toIso8601String(),
      'completed_at': row.completedAt?.toIso8601String(),
      'reading_type': row.readingType,
      'target_value': row.targetValue,
      'completed_value': row.completedValue,
      'unit': row.unit,
      'source_name': row.sourceName,
      'start_reference': row.startReference,
      'end_reference': row.endReference,
      'duration_minutes': row.durationMinutes,
      'session_values_json': row.sessionValuesJson,
      'note': row.note,
    };
  }

  ReadingLogsCompanion payloadToCompanion(
    Map<String, dynamic> payload, {
    required String trackerItemLocalId,
  }) {
    final remoteId = (payload['remote_id'] ?? payload['id']) as String?;
    if (remoteId == null) {
      throw FormatException(
        'Reading log payload requires "remote_id" or "id".',
        payload,
      );
    }
    return ReadingLogsCompanion.insert(
      id: '', // Will be assigned by applier if new
      remoteId: Value(remoteId),
      userId: Value(payload['user_id'] as String?),
      trackerItemId: trackerItemLocalId,
      logDate: parseLocalDateOnly(payload['log_date'] as String),
      loggedAt: payload['logged_at'] != null
          ? Value(DateTime.parse(payload['logged_at'] as String))
          : const Value.absent(),
      completedAt: payload['completed_at'] != null
          ? Value(DateTime.parse(payload['completed_at'] as String))
          : const Value.absent(),
      readingType: payload['reading_type'] != null
          ? Value(payload['reading_type'] as String)
          : const Value.absent(),
      targetValue: Value(payload['target_value'] as double?),
      completedValue: payload['completed_value'] != null
          ? Value((payload['completed_value'] as num).toDouble())
          : const Value.absent(),
      unit: payload['unit'] != null
          ? Value(payload['unit'] as String)
          : const Value.absent(),
      sourceName: Value(payload['source_name'] as String?),
      startReference: Value(payload['start_reference'] as String?),
      endReference: Value(payload['end_reference'] as String?),
      durationMinutes: Value(payload['duration_minutes'] as int?),
      sessionValuesJson: Value(payload['session_values_json'] as String?),
      note: Value(payload['note'] as String?),
      syncStatus: const Value('synced'),
      createdAt: Value(DateTime.parse(payload['created_at'] as String)),
      updatedAt: Value(DateTime.parse(payload['updated_at'] as String)),
      deletedAt: payload['deleted_at'] != null
          ? Value(DateTime.parse(payload['deleted_at'] as String))
          : const Value.absent(),
      version: Value(payload['version'] as int),
      sourceDeviceId: Value(payload['source_device_id'] as String?),
    );
  }

  Map<String, dynamic> itemToPayload(
    TrackerItem row, {
    String? categoryRemoteId,
  }) {
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,

      'section': row.section,
      'category_id': categoryRemoteId ?? row.categoryId,
      'category_local_id': row.categoryId,
      'category_remote_id': categoryRemoteId,
      'title': row.title,
      'description': row.description,
      'tracker_type': row.trackerType,
      'target_value': row.targetValue,
      'target_amount': row.targetValue?.toInt(),
      'unit': row.unit,
      'icon_key': row.iconKey,
      'color_token': row.colorToken,
      'sort_order': row.sortOrder,
      'is_default': row.isDefault,
      'is_favorite': row.isFavorite,
      'is_archived': row.isArchived,
      'reminder_enabled': row.reminderEnabled,
      'routine_slot': row.routineSlot,
      'source_type': _extractMetadata(row.metadataJson, 'source_type'),
      'schedule_json': _decodeSchedule(row.metadataJson),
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
    if (jsonString == null || jsonString.trim().isEmpty)
      return <String, dynamic>{};
    try {
      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
      return decoded['schedule_json'] ?? <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }
}
