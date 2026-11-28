import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class DuaUserStateSyncMapper implements SyncPayloadMapper<DuaUserState> {
  const DuaUserStateSyncMapper();

  @override
  Map<String, dynamic> toPayload(DuaUserState row) {
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'dua_id': row.duaId,
      'is_favorite': row.isFavorite,
      'personal_note': row.personalNote,
    };
  }

  DuaUserStatesCompanion payloadToCompanion(Map<String, dynamic> payload) {
    final remoteId = (payload['remote_id'] ?? payload['id'])?.toString();
    if (remoteId == null) {
      throw FormatException(
        'Dua user state payload requires "remote_id" or "id".',
        payload,
      );
    }
    final duaId = (payload['dua_id'] ?? payload['duaId'])?.toString();
    if (duaId == null) {
      throw FormatException(
        'Dua user state payload requires "dua_id".',
        payload,
      );
    }

    final createdAtStr = (payload['created_at'] ?? payload['createdAt'])
        ?.toString();
    final updatedAtStr = (payload['updated_at'] ?? payload['updatedAt'])
        ?.toString();
    final deletedAtStr = (payload['deleted_at'] ?? payload['deletedAt'])
        ?.toString();

    final createdAt = createdAtStr != null
        ? DateTime.tryParse(createdAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final updatedAt = updatedAtStr != null
        ? DateTime.tryParse(updatedAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final deletedAt = deletedAtStr != null
        ? DateTime.tryParse(deletedAtStr)?.toUtc()
        : null;

    final rawVersion = payload['version'];
    final int version = rawVersion is num
        ? rawVersion.toInt()
        : (rawVersion is String ? (int.tryParse(rawVersion) ?? 1) : 1);

    final rawFavorite = payload['is_favorite'] ?? payload['isFavorite'];
    final bool isFavorite = rawFavorite == true || rawFavorite == 'true';

    final personalNote = (payload['personal_note'] ?? payload['personalNote'])
        ?.toString();
    final userId = (payload['user_id'] ?? payload['userId'])?.toString();
    final sourceDeviceId =
        (payload['source_device_id'] ?? payload['sourceDeviceId'])?.toString();

    return DuaUserStatesCompanion.insert(
      id: '', // Will be assigned by applier if new
      remoteId: Value(remoteId),
      userId: Value(userId),
      duaId: duaId,
      isFavorite: Value(isFavorite),
      personalNote: Value(personalNote),
      syncStatus: const Value('synced'),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt != null ? Value(deletedAt) : const Value.absent(),
      version: Value(version),
      sourceDeviceId: Value(sourceDeviceId),
    );
  }
}
