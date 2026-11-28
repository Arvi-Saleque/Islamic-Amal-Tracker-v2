import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../../../../core/sync/domain/sync_date_utils.dart';

class KazaSyncMapper {
  const KazaSyncMapper();

  Map<String, dynamic> trackerToPayload(KazaTracker row) {
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'prayer_name': row.prayerName,
      'pending_count': row.pendingCount,
      'completed_count': row.completedCount,
      'daily_target': row.dailyTarget,
    };
  }

  Map<String, dynamic> logToPayload(KazaLog row) {
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'prayer_name': row.prayerName,
      'log_date': syncDateOnly(row.logDate),
      'count': row.count,
      'logged_at': row.loggedAt?.toUtc().toIso8601String(),
      'note': row.note,
    };
  }

  KazaTrackersCompanion trackerPayloadToCompanion(
    Map<String, dynamic> payload,
  ) {
    final deletedAtStr = _stringValue(payload, 'deleted_at');
    final createdAtStr = _stringValue(payload, 'created_at');
    final updatedAtStr = _stringValue(payload, 'updated_at');
    final remoteId =
        _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id');
    if (remoteId == null) {
      throw FormatException(
        'Kaza tracker payload requires "remote_id" or "id".',
        payload,
      );
    }

    final createdAt = createdAtStr != null
        ? DateTime.tryParse(createdAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final updatedAt = updatedAtStr != null
        ? DateTime.tryParse(updatedAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final deletedAt = deletedAtStr != null
        ? DateTime.tryParse(deletedAtStr)?.toUtc()
        : null;
    final prayerName =
        _stringValue(payload, 'prayer_name') ??
        _stringValue(payload, 'prayer_key') ??
        'fajr';

    return KazaTrackersCompanion(
      id: Value(remoteId),
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      version: Value(_intValue(payload, 'version') ?? 1),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')),
      prayerName: Value(prayerName),
      pendingCount: Value(_intValue(payload, 'pending_count') ?? 0),
      completedCount: Value(_intValue(payload, 'completed_count') ?? 0),
      dailyTarget: Value(_intValue(payload, 'daily_target')),
      deletedAt: Value(deletedAt),
    );
  }

  KazaLogsCompanion logPayloadToCompanion(Map<String, dynamic> payload) {
    final deletedAtStr = _stringValue(payload, 'deleted_at');
    final loggedAtStr = _stringValue(payload, 'logged_at');
    final createdAtStr = _stringValue(payload, 'created_at');
    final updatedAtStr = _stringValue(payload, 'updated_at');

    final logDateStr =
        _stringValue(payload, 'log_date') ??
        _stringValue(payload, 'local_date');
    if (logDateStr == null) {
      throw FormatException(
        'Kaza log payload requires "log_date" or "local_date".',
        payload,
      );
    }
    final remoteId =
        _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id');
    if (remoteId == null) {
      throw FormatException(
        'Kaza log payload requires "remote_id" or "id".',
        payload,
      );
    }

    final createdAt = createdAtStr != null
        ? DateTime.tryParse(createdAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final updatedAt = updatedAtStr != null
        ? DateTime.tryParse(updatedAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final deletedAt = deletedAtStr != null
        ? DateTime.tryParse(deletedAtStr)?.toUtc()
        : null;
    final loggedAt = loggedAtStr != null
        ? DateTime.tryParse(loggedAtStr)?.toUtc()
        : null;
    final prayerName =
        _stringValue(payload, 'prayer_name') ??
        _stringValue(payload, 'prayer_key') ??
        'fajr';

    return KazaLogsCompanion(
      id: Value(remoteId),
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      version: Value(_intValue(payload, 'version') ?? 1),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')),
      prayerName: Value(prayerName),
      logDate: Value(parseLocalDateOnly(logDateStr)),
      count: Value(_intValue(payload, 'count') ?? 0),
      note: Value(_stringValue(payload, 'note')),
      deletedAt: Value(deletedAt),
      loggedAt: Value(loggedAt),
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
              (e) => e.isEmpty ? '' : '${e[0].toUpperCase()}${e.substring(1)}',
            )
            .join('');
  }
}
