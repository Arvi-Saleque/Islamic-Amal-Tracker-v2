import 'package:drift/drift.dart';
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

      'local_date': row.prayerDate.toIso8601String(),
      'prayer_key': row.prayerName,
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

  PrayerLogsCompanion payloadToCompanion(Map<String, dynamic> payload) {
    final deletedAtStr = _stringValue(payload, 'deleted_at');
    final loggedAtStr = _stringValue(payload, 'logged_at');
    final completedAtStr = _stringValue(payload, 'completed_at');
    final localDateStr = _stringValue(payload, 'local_date')!;
    final remoteId =
        _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id');
    if (remoteId == null) {
      throw FormatException(
        'Prayer log payload requires "remote_id" or "id".',
        payload,
      );
    }

    return PrayerLogsCompanion(
      id: Value(remoteId),
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')!),
      createdAt: Value(DateTime.parse(_stringValue(payload, 'created_at')!)),
      updatedAt: Value(DateTime.parse(_stringValue(payload, 'updated_at')!)),
      version: Value(_intValue(payload, 'version')!),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')!),
      prayerDate: Value(DateTime.parse(localDateStr)),
      prayerName: Value(_stringValue(payload, 'prayer_key')!),
      fardRakat: Value(_intValue(payload, 'fard_rakat')!),
      fardStatus: Value(_stringValue(payload, 'fard_status')!),
      punctualityStatus: Value(_stringValue(payload, 'punctuality_status')!),
      jamaatStatus: Value(_stringValue(payload, 'jamaat_status')!),
      sunnahBeforeRakat: Value(_intValue(payload, 'sunnah_before_rakat')!),
      sunnahBeforeStatus: Value(_stringValue(payload, 'sunnah_before_status')!),
      sunnahAfterRakat: Value(_intValue(payload, 'sunnah_after_rakat')!),
      sunnahAfterStatus: Value(_stringValue(payload, 'sunnah_after_status')!),
      witrRakat: Value(_intValue(payload, 'witr_rakat')!),
      witrStatus: Value(_stringValue(payload, 'witr_status')!),
      isJumuah: Value(_boolValue(payload, 'is_jumuah') ?? false),
      jumuahStatus: Value(
        _stringValue(payload, 'jumuah_status') ?? 'not_marked',
      ),
      isArchived: Value(_boolValue(payload, 'is_archived') ?? false),
      note: Value(_stringValue(payload, 'note')),
      deletedAt: Value(
        deletedAtStr != null ? DateTime.parse(deletedAtStr) : null,
      ),
      loggedAt: Value(loggedAtStr != null ? DateTime.parse(loggedAtStr) : null),
      completedAt: Value(
        completedAtStr != null ? DateTime.parse(completedAtStr) : null,
      ),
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

  bool? _boolValue(Map<String, dynamic> payload, String key) {
    final val = payload[key] ?? payload[_camelCase(key)];
    if (val is bool) return val;
    return null;
  }

  String _camelCase(String snakeCase) {
    final parts = snakeCase.split('_');
    if (parts.isEmpty) return snakeCase;
    return parts.first +
        parts
            .skip(1)
            .map(
              (e) =>
                  e.isEmpty ? '' : '\${e[0].toUpperCase()}\${e.substring(1)}',
            )
            .join('');
  }
}
