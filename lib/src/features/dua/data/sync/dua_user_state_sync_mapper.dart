import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class DuaUserStateSyncMapper implements SyncPayloadMapper<DuaUserState> {
  const DuaUserStateSyncMapper();

  @override
  Map<String, dynamic> toPayload(DuaUserState row) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'dua_id': row.duaId,
      'is_favorite': row.isFavorite,
      'personal_note': row.personalNote,
    };
  }
}
