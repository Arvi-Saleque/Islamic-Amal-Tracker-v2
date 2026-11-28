import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class SettingsSyncMapper implements SyncPayloadMapper<AppSetting> {
  const SettingsSyncMapper();

  @override
  Map<String, dynamic> toPayload(AppSetting row) {
    return {
      'key': row.key,
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'value': row.value,
    };
  }
}
