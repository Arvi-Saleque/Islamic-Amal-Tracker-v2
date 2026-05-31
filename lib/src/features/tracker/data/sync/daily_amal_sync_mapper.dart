import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class DailyAmalSyncMapper implements SyncPayloadMapper<DailyAmalLog> {
  const DailyAmalSyncMapper();

  @override
  Map<String, dynamic> toPayload(
    DailyAmalLog row, {
    String? trackerItemRemoteId,
  }) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'tracker_item_id': trackerItemRemoteId ?? row.trackerItemId,
      'tracker_item_local_id': row.trackerItemId,
      'tracker_item_remote_id': trackerItemRemoteId,
      'local_date': row.logDate.toIso8601String(),
      'completed_value': row.completedValue,
      'logged_at': row.loggedAt?.toIso8601String(),
      'completed_at': row.completedAt?.toIso8601String(),
      'is_completed': row.isCompleted,
      'note': row.note,
    };
  }
}
