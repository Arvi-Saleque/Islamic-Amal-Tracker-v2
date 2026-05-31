import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class DhikrSyncMapper implements SyncPayloadMapper<DhikrLog> {
  const DhikrSyncMapper();

  @override
  Map<String, dynamic> toPayload(DhikrLog row) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'tracker_item_id': row.trackerItemId,
      'log_date': row.logDate.toIso8601String(),
      'logged_at': row.loggedAt?.toIso8601String(),
      'completed_at': row.completedAt?.toIso8601String(),
      'target_count': row.targetCount,
      'completed_count': row.completedCount,
      'session_count': row.sessionCount,
      'note': row.note,
    };
  }
}
