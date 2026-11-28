import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_date_utils.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

class ReflectionSyncMapper implements SyncPayloadMapper<GunahLog> {
  const ReflectionSyncMapper();

  @override
  Map<String, dynamic> toPayload(GunahLog row, {String? trackerItemRemoteId}) {
    final content = _contentForRow(row);
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,
      'local_date': syncDateOnly(row.logDate),
      'content': content,
      'is_private': row.isPrivate,
      'metadata_json': {
        'tracker_item_local_id': row.trackerItemId,
        'tracker_item_remote_id': trackerItemRemoteId,
        'status': row.status,
        'resistance_count': row.resistanceCount,
        'note': row.note,
        'logged_at': row.loggedAt?.toUtc().toIso8601String(),
        'completed_at': row.completedAt?.toUtc().toIso8601String(),
        'reflection_type': row.reflectionType,
        'mood': row.mood,
        'short_note': row.shortNote,
        'tomorrow_intention': row.tomorrowIntention,
        'mistake_type': row.mistakeType,
        'mistake_text': row.mistakeText,
        'correction_action_type': row.correctionActionType,
        'correction_action_text': row.correctionActionText,
        'correction_status': row.correctionStatus,
        'correction_target': row.correctionTarget,
        'correction_completed_count': row.correctionCompletedCount,
        'correction_completed_at': row.correctionCompletedAt
            ?.toUtc()
            .toIso8601String(),
        'trigger_reason': row.triggerReason,
        'prevention_plan': row.preventionPlan,
        'extra_private_note': row.extraPrivateNote,
      },
    };
  }

  GunahLogsCompanion payloadToCompanion(
    Map<String, dynamic> payload, {
    required String trackerItemLocalId,
  }) {
    final remoteId = _requiredString(
      payload,
      payload.containsKey('remote_id') ? 'remote_id' : 'id',
    );
    final metadata = _metadataMap(payload['metadata_json']);
    final note =
        _stringValue(metadata, 'note') ?? _stringValue(payload, 'content');
    return GunahLogsCompanion.insert(
      id: remoteId,
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')),
      trackerItemId: trackerItemLocalId,
      logDate: _localDateValue(payload, 'local_date'),
      loggedAt: Value(_optionalDate(metadata, 'logged_at')),
      completedAt: Value(_optionalDate(metadata, 'completed_at')),
      status: Value(
        _stringValue(metadata, 'status') ?? GunahStatus.needsReflection.value,
      ),
      resistanceCount: Value(_intValue(metadata, 'resistance_count')),
      note: Value(note),
      isPrivate: Value(_boolValue(payload, 'is_private') ?? true),
      createdAt: Value(_dateValue(payload, 'created_at')),
      updatedAt: Value(_dateValue(payload, 'updated_at')),
      deletedAt: Value(_optionalDate(payload, 'deleted_at')),
      version: Value(_intValue(payload, 'version') ?? 1),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')),
      reflectionType: Value(
        _stringValue(metadata, 'reflection_type') ?? 'daily_reflection',
      ),
      mood: Value(_stringValue(metadata, 'mood')),
      shortNote: Value(_stringValue(metadata, 'short_note')),
      tomorrowIntention: Value(_stringValue(metadata, 'tomorrow_intention')),
      mistakeType: Value(_stringValue(metadata, 'mistake_type')),
      mistakeText: Value(_stringValue(metadata, 'mistake_text')),
      correctionActionType: Value(
        _stringValue(metadata, 'correction_action_type'),
      ),
      correctionActionText: Value(
        _stringValue(metadata, 'correction_action_text'),
      ),
      correctionStatus: Value(_stringValue(metadata, 'correction_status')),
      correctionTarget: Value(_intValue(metadata, 'correction_target')),
      correctionCompletedCount: Value(
        _intValue(metadata, 'correction_completed_count'),
      ),
      correctionCompletedAt: Value(
        _optionalDate(metadata, 'correction_completed_at'),
      ),
      triggerReason: Value(_stringValue(metadata, 'trigger_reason')),
      preventionPlan: Value(_stringValue(metadata, 'prevention_plan')),
      extraPrivateNote: Value(_stringValue(metadata, 'extra_private_note')),
    );
  }

  String? trackerItemRemoteIdFromPayload(Map<String, dynamic> payload) {
    final metadata = _metadataMap(payload['metadata_json']);
    return _stringValue(metadata, 'tracker_item_remote_id');
  }

  String? trackerItemLocalIdFromPayload(Map<String, dynamic> payload) {
    final metadata = _metadataMap(payload['metadata_json']);
    return _stringValue(metadata, 'tracker_item_local_id');
  }
}

String _contentForRow(GunahLog row) {
  final trimmedNote = row.note?.trim();
  if (trimmedNote != null && trimmedNote.isNotEmpty) {
    return trimmedNote;
  }
  final trimmedStatus = row.status.trim();
  return trimmedStatus.isNotEmpty
      ? trimmedStatus
      : GunahStatus.needsReflection.value;
}

Map<String, dynamic> _metadataMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return const <String, dynamic>{};
}

String _requiredString(Map<String, dynamic> payload, String key) {
  final value = _stringValue(payload, key);
  if (value == null) {
    throw FormatException('Reflection log payload requires "$key".', payload);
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

bool? _boolValue(Map<String, dynamic> payload, String key) {
  final value = payload[key];
  if (value == null) return null;
  if (value is bool) return value;
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'true':
        return true;
      case 'false':
        return false;
    }
  }
  return null;
}

DateTime _dateValue(Map<String, dynamic> payload, String key) {
  final value = _optionalDate(payload, key);
  if (value == null) {
    throw FormatException('Reflection log payload requires "$key".', payload);
  }
  return value;
}

DateTime _localDateValue(Map<String, dynamic> payload, String key) {
  final value = payload[key];
  if (value == null) {
    throw FormatException('Reflection log payload requires "$key".', payload);
  }
  if (value is DateTime) {
    return DateTime(value.year, value.month, value.day);
  }
  if (value is String && value.trim().isNotEmpty) {
    return parseLocalDateOnly(value);
  }
  throw FormatException(
    'Reflection log payload field "$key" must be a valid date string.',
    payload,
  );
}

DateTime? _optionalDate(Map<String, dynamic> payload, String key) {
  final value = payload[key];
  if (value == null) return null;
  if (value is DateTime) return value.toUtc();
  if (value is String && value.trim().isNotEmpty) {
    final trimmed = value.trim();
    final normalized = trimmed.length == 10
        ? '${trimmed}T00:00:00.000Z'
        : trimmed;
    final parsed = DateTime.tryParse(normalized);
    if (parsed != null) return parsed.toUtc();
  }
  throw FormatException(
    'Reflection log payload field "$key" must be an ISO timestamp.',
    payload,
  );
}
