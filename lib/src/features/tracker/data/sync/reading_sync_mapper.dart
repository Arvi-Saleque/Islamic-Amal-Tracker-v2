import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/item_metadata_sync.dart';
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
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'tracker_item_id': trackerItemRemoteId ?? row.trackerItemId,
      'tracker_item_local_id': row.trackerItemId,
      'tracker_item_remote_id': trackerItemRemoteId,
      'log_date': syncDateOnly(row.logDate),
      'logged_at': row.loggedAt?.toUtc().toIso8601String(),
      'completed_at': row.completedAt?.toUtc().toIso8601String(),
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
    final remoteId = (payload['remote_id'] ?? payload['id'])?.toString();
    if (remoteId == null) {
      throw FormatException(
        'Reading log payload requires "remote_id" or "id".',
        payload,
      );
    }
    final logDateStr = (payload['log_date'] ?? payload['local_date'])
        ?.toString();
    if (logDateStr == null) {
      throw FormatException(
        'Reading log payload requires "log_date" or "local_date".',
        payload,
      );
    }

    final createdAtStr = (payload['created_at'] ?? payload['createdAt'])
        ?.toString();
    final updatedAtStr = (payload['updated_at'] ?? payload['updatedAt'])
        ?.toString();
    final loggedAtStr = (payload['logged_at'] ?? payload['loggedAt'])
        ?.toString();
    final completedAtStr = (payload['completed_at'] ?? payload['completedAt'])
        ?.toString();
    final deletedAtStr = (payload['deleted_at'] ?? payload['deletedAt'])
        ?.toString();

    final createdAt = createdAtStr != null
        ? DateTime.tryParse(createdAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final updatedAt = updatedAtStr != null
        ? DateTime.tryParse(updatedAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final loggedAt = loggedAtStr != null
        ? DateTime.tryParse(loggedAtStr)?.toUtc()
        : null;
    final completedAt = completedAtStr != null
        ? DateTime.tryParse(completedAtStr)?.toUtc()
        : null;
    final deletedAt = deletedAtStr != null
        ? DateTime.tryParse(deletedAtStr)?.toUtc()
        : null;

    final targetValue = (payload['target_value'] as num?)?.toDouble();
    final completedValue = (payload['completed_value'] as num?)?.toDouble();
    final durationMinutes = (payload['duration_minutes'] as num?)?.toInt();
    final rawVersion = payload['version'];
    final version = rawVersion is num
        ? rawVersion.toInt()
        : (rawVersion is String ? (int.tryParse(rawVersion) ?? 1) : 1);

    return ReadingLogsCompanion.insert(
      // A new row takes its server id, like dhikr logs. An empty id made the
      // second pulled reading log fail on reading_logs.id (UNIQUE).
      id: remoteId,
      remoteId: Value(remoteId),
      userId: Value(payload['user_id']?.toString()),
      trackerItemId: trackerItemLocalId,
      logDate: parseLocalDateOnly(logDateStr),
      loggedAt: loggedAt != null ? Value(loggedAt) : const Value.absent(),
      completedAt: completedAt != null
          ? Value(completedAt)
          : const Value.absent(),
      readingType: payload['reading_type'] != null
          ? Value(payload['reading_type'].toString())
          : const Value.absent(),
      targetValue: Value(targetValue),
      completedValue: completedValue != null
          ? Value(completedValue)
          : const Value.absent(),
      unit: payload['unit'] != null
          ? Value(payload['unit'].toString())
          : const Value.absent(),
      sourceName: Value(payload['source_name']?.toString()),
      startReference: Value(payload['start_reference']?.toString()),
      endReference: Value(payload['end_reference']?.toString()),
      durationMinutes: Value(durationMinutes),
      sessionValuesJson: Value(payload['session_values_json']?.toString()),
      note: Value(payload['note']?.toString()),
      syncStatus: const Value('synced'),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt != null ? Value(deletedAt) : const Value.absent(),
      version: Value(version),
      sourceDeviceId: Value(payload['source_device_id']?.toString()),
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
      // The whole metadata; before 2026-11-17 only source_type reached the
      // server.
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
