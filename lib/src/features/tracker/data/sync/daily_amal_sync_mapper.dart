import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_date_utils.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class DailyAmalSyncMapper implements SyncPayloadMapper<DailyAmalLog> {
  const DailyAmalSyncMapper();

  @override
  Map<String, dynamic> toPayload(
    DailyAmalLog row, {
    String? trackerItemRemoteId,
  }) {
    final stableTrackerItemRemoteId = _requiredString(
      trackerItemRemoteId,
      'trackerItemRemoteId',
    );

    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'tracker_item_id': stableTrackerItemRemoteId,
      'tracker_item_local_id': row.trackerItemId,
      'tracker_item_remote_id': stableTrackerItemRemoteId,
      'local_date': syncDateOnly(row.logDate),
      'completed_value': row.completedValue,
      'logged_at': row.loggedAt?.toUtc().toIso8601String(),
      'completed_at': row.completedAt?.toUtc().toIso8601String(),
      'is_completed': row.isCompleted,
      'note': row.note,
    };
  }

  DailyAmalLogsCompanion payloadToCompanion(
    Map<String, dynamic> payload, {
    required String trackerItemLocalId,
  }) {
    final remoteId = _requiredString(
      _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id'),
      'remote_id',
    );
    final logDate =
        _localDateValue(payload, 'local_date') ??
        _localDateValue(payload, 'log_date');
    if (logDate == null) {
      throw FormatException(
        'Daily amal payload requires ISO date "local_date".',
        payload,
      );
    }

    return DailyAmalLogsCompanion.insert(
      id: remoteId,
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')),
      trackerItemId: trackerItemLocalId,
      logDate: logDate,
      completedValue: Value(_doubleValue(payload, 'completed_value')),
      loggedAt: Value(_dateValue(payload, 'logged_at')),
      completedAt: Value(_dateValue(payload, 'completed_at')),
      isCompleted: Value(_boolValue(payload, 'is_completed') ?? false),
      note: Value(_stringValue(payload, 'note')),
      createdAt: Value(_requiredDate(payload, 'created_at')),
      updatedAt: Value(_requiredDate(payload, 'updated_at')),
      deletedAt: Value(_dateValue(payload, 'deleted_at')),
      version: Value(_intValue(payload, 'version') ?? 1),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')),
    );
  }

  static String _requiredString(String? value, String fieldName) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      throw ArgumentError.value(
        value,
        fieldName,
        'Daily amal sync requires a stable tracker item remote ID.',
      );
    }
    return trimmed;
  }

  static String? _stringValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return value.toString();
  }

  static int? _intValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _doubleValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static bool? _boolValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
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

  static DateTime _requiredDate(Map<String, dynamic> payload, String key) {
    final value = _dateValue(payload, key);
    if (value == null) {
      throw FormatException('Daily amal payload requires ISO "$key".', payload);
    }
    return value;
  }

  static DateTime? _localDateValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is DateTime) {
      return DateTime(value.year, value.month, value.day);
    }
    if (value is String && value.trim().isNotEmpty) {
      return parseLocalDateOnly(value);
    }
    return null;
  }

  static DateTime? _dateValue(Map<String, dynamic> payload, String key) {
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
    return null;
  }
}
