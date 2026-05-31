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
}
