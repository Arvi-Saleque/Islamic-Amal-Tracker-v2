import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class KazaSyncMapper {
  const KazaSyncMapper();

  Map<String, dynamic> trackerToPayload(KazaTracker row) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'prayer_name': row.prayerName,
      'pending_count': row.pendingCount,
      'completed_count': row.completedCount,
      'daily_target': row.dailyTarget,
    };
  }

  Map<String, dynamic> logToPayload(KazaLog row) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'prayer_name': row.prayerName,
      'log_date': row.logDate.toIso8601String(),
      'count': row.count,
      'logged_at': row.loggedAt?.toIso8601String(),
      'note': row.note,
    };
  }

  KazaTrackersCompanion trackerPayloadToCompanion(
    Map<String, dynamic> payload,
  ) {
    final deletedAtStr = _stringValue(payload, 'deleted_at');
    final remoteId =
        _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id');
    if (remoteId == null) {
      throw FormatException(
        'Kaza tracker payload requires "remote_id" or "id".',
        payload,
      );
    }

    return KazaTrackersCompanion(
      id: Value(remoteId),
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')!),
      createdAt: Value(DateTime.parse(_stringValue(payload, 'created_at')!)),
      updatedAt: Value(DateTime.parse(_stringValue(payload, 'updated_at')!)),
      version: Value(_intValue(payload, 'version')!),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')!),
      prayerName: Value(_stringValue(payload, 'prayer_name')!),
      pendingCount: Value(_intValue(payload, 'pending_count')!),
      completedCount: Value(_intValue(payload, 'completed_count')!),
      dailyTarget: Value(_intValue(payload, 'daily_target')),
      deletedAt: Value(
        deletedAtStr != null ? DateTime.parse(deletedAtStr) : null,
      ),
    );
  }

  KazaLogsCompanion logPayloadToCompanion(Map<String, dynamic> payload) {
    final deletedAtStr = _stringValue(payload, 'deleted_at');
    final loggedAtStr = _stringValue(payload, 'logged_at');
    final logDateStr = _stringValue(payload, 'log_date')!;
    final remoteId =
        _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id');
    if (remoteId == null) {
      throw FormatException(
        'Kaza log payload requires "remote_id" or "id".',
        payload,
      );
    }

    return KazaLogsCompanion(
      id: Value(remoteId),
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')!),
      createdAt: Value(DateTime.parse(_stringValue(payload, 'created_at')!)),
      updatedAt: Value(DateTime.parse(_stringValue(payload, 'updated_at')!)),
      version: Value(_intValue(payload, 'version')!),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')!),
      prayerName: Value(_stringValue(payload, 'prayer_name')!),
      logDate: Value(DateTime.parse(logDateStr)),
      count: Value(_intValue(payload, 'count')!),
      note: Value(_stringValue(payload, 'note')),
      deletedAt: Value(
        deletedAtStr != null ? DateTime.parse(deletedAtStr) : null,
      ),
      loggedAt: Value(loggedAtStr != null ? DateTime.parse(loggedAtStr) : null),
    );
  }

  String? _stringValue(Map<String, dynamic> payload, String key) {
    final val = payload[key] ?? payload[_camelCase(key)];
    return val?.toString();
  }

  int? _intValue(Map<String, dynamic> payload, String key) {
    final val = payload[key] ?? payload[_camelCase(key)];
    if (val is int) return val;
    if (val is String) return int.tryParse(val);
    return null;
  }

  String _camelCase(String snakeCase) {
    final parts = snakeCase.split('_');
    if (parts.isEmpty) return snakeCase;
    return parts.first +
        parts
            .skip(1)
            .map(
              (e) =>
                  e.isEmpty ? '' : '\${e[0].toUpperCase()}\${e.substring(1)}',
            )
            .join('');
  }
}
