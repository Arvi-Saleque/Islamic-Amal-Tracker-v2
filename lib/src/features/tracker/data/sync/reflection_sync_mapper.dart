import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_date_utils.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class ReflectionSyncMapper implements SyncPayloadMapper<GunahLog> {
  const ReflectionSyncMapper();

  @override
  Map<String, dynamic> toPayload(GunahLog row, {String? trackerItemRemoteId}) {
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
      'status': row.status,
      'resistance_count': row.resistanceCount,
      'note': row.note,
      'is_private': row.isPrivate,
    };
  }
}
