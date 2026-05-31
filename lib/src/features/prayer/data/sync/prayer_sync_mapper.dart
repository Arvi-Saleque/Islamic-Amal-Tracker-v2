import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class PrayerSyncMapper implements SyncPayloadMapper<PrayerLog> {
  const PrayerSyncMapper();

  @override
  Map<String, dynamic> toPayload(PrayerLog row) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'prayer_date': row.prayerDate.toIso8601String(),
      'prayer_name': row.prayerName,
      'fard_rakat': row.fardRakat,
      'fard_status': row.fardStatus,
      'punctuality_status': row.punctualityStatus,
      'jamaat_status': row.jamaatStatus,
      'sunnah_before_rakat': row.sunnahBeforeRakat,
      'sunnah_before_status': row.sunnahBeforeStatus,
      'sunnah_after_rakat': row.sunnahAfterRakat,
      'sunnah_after_status': row.sunnahAfterStatus,
      'witr_rakat': row.witrRakat,
      'witr_status': row.witrStatus,
      'is_jumuah': row.isJumuah,
      'jumuah_status': row.jumuahStatus,
      'note': row.note,
      'logged_at': row.loggedAt?.toIso8601String(),
      'completed_at': row.completedAt?.toIso8601String(),
      'is_archived': row.isArchived,
    };
  }
}
