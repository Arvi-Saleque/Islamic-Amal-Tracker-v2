import 'package:drift/drift.dart';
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

  DuaUserStatesCompanion payloadToCompanion(Map<String, dynamic> payload) {
    final remoteId = (payload['remote_id'] ?? payload['id']) as String?;
    if (remoteId == null) {
      throw FormatException(
        'Dua user state payload requires "remote_id" or "id".',
        payload,
      );
    }
    return DuaUserStatesCompanion.insert(
      id: '', // Will be assigned by applier if new
      remoteId: Value(remoteId),
      userId: Value(payload['user_id'] as String?),
      duaId: payload['dua_id'] as String,
      isFavorite: Value(
        payload['is_favorite'] == true || payload['is_favorite'] == 'true',
      ),
      personalNote: Value(payload['personal_note'] as String?),
      syncStatus: const Value('synced'),
      createdAt: Value(DateTime.parse(payload['created_at'] as String)),
      updatedAt: Value(DateTime.parse(payload['updated_at'] as String)),
      deletedAt: payload['deleted_at'] != null
          ? Value(DateTime.parse(payload['deleted_at'] as String))
          : const Value.absent(),
      version: Value(payload['version'] as int),
      sourceDeviceId: Value(payload['source_device_id'] as String?),
    );
  }
}
