import 'package:drift/drift.dart';
import '../../../../../core/sync/domain/sync_contracts.dart';
import '../../../../../core/sync/domain/sync_date_utils.dart';
import '../../../../core/database/app_database.dart';

class PrayerSyncMapper implements SyncPayloadMapper<PrayerLog> {
  const PrayerSyncMapper();

  @override
  Map<String, dynamic> toPayload(PrayerLog row) {
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'local_date': syncDateOnly(row.prayerDate),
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
      'logged_at': row.loggedAt?.toUtc().toIso8601String(),
      'completed_at': row.completedAt?.toUtc().toIso8601String(),
      'is_archived': row.isArchived,
    };
  }

  PrayerLogsCompanion payloadToCompanion(Map<String, dynamic> payload) {
    final deletedAtStr = _stringValue(payload, 'deleted_at');
    final loggedAtStr = _stringValue(payload, 'logged_at');
    final completedAtStr = _stringValue(payload, 'completed_at');
    final createdAtStr = _stringValue(payload, 'created_at');
    final updatedAtStr = _stringValue(payload, 'updated_at');

    final localDateStr =
        _stringValue(payload, 'local_date') ??
        _stringValue(payload, 'prayer_date');
    if (localDateStr == null) {
      throw FormatException(
        'Prayer log payload requires "local_date" or "prayer_date".',
        payload,
      );
    }
    final remoteId =
        _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id');
    if (remoteId == null) {
      throw FormatException(
        'Prayer log payload requires "remote_id" or "id".',
        payload,
      );
    }

    final createdAt = createdAtStr != null
        ? DateTime.tryParse(createdAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final updatedAt = updatedAtStr != null
        ? DateTime.tryParse(updatedAtStr)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final deletedAt = deletedAtStr != null
        ? DateTime.tryParse(deletedAtStr)?.toUtc()
        : null;
    final loggedAt = loggedAtStr != null
        ? DateTime.tryParse(loggedAtStr)?.toUtc()
        : null;
    final completedAt = completedAtStr != null
        ? DateTime.tryParse(completedAtStr)?.toUtc()
        : null;

    final prayerKey =
        _stringValue(payload, 'prayer_key') ??
        _stringValue(payload, 'prayer_name') ??
        'fajr';
    final fardRakat = _intValue(payload, 'fard_rakat') ?? 2;
    final fardStatus = _stringValue(payload, 'fard_status') ?? 'not_marked';
    final punctualityStatus =
        _stringValue(payload, 'punctuality_status') ?? 'not_applicable';
    final jamaatStatus =
        _stringValue(payload, 'jamaat_status') ?? 'not_applicable';
    final sunnahBeforeRakat = _intValue(payload, 'sunnah_before_rakat') ?? 0;
    final sunnahBeforeStatus =
        _stringValue(payload, 'sunnah_before_status') ?? 'not_applicable';
    final sunnahAfterRakat = _intValue(payload, 'sunnah_after_rakat') ?? 0;
    final sunnahAfterStatus =
        _stringValue(payload, 'sunnah_after_status') ?? 'not_applicable';
    final witrRakat = _intValue(payload, 'witr_rakat') ?? 0;
    final witrStatus = _stringValue(payload, 'witr_status') ?? 'not_applicable';

    return PrayerLogsCompanion(
      id: Value(remoteId),
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      version: Value(_intValue(payload, 'version') ?? 1),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')),
      prayerDate: Value(parseLocalDateOnly(localDateStr)),
      prayerName: Value(prayerKey),
      fardRakat: Value(fardRakat),
      fardStatus: Value(fardStatus),
      punctualityStatus: Value(punctualityStatus),
      jamaatStatus: Value(jamaatStatus),
      sunnahBeforeRakat: Value(sunnahBeforeRakat),
      sunnahBeforeStatus: Value(sunnahBeforeStatus),
      sunnahAfterRakat: Value(sunnahAfterRakat),
      sunnahAfterStatus: Value(sunnahAfterStatus),
      witrRakat: Value(witrRakat),
      witrStatus: Value(witrStatus),
      isJumuah: Value(_boolValue(payload, 'is_jumuah') ?? false),
      jumuahStatus: Value(
        _stringValue(payload, 'jumuah_status') ?? 'not_marked',
      ),
      isArchived: Value(_boolValue(payload, 'is_archived') ?? false),
      note: Value(_stringValue(payload, 'note')),
      deletedAt: Value(deletedAt),
      loggedAt: Value(loggedAt),
      completedAt: Value(completedAt),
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
              (e) => e.isEmpty ? '' : '${e[0].toUpperCase()}${e.substring(1)}',
            )
            .join('');
  }
}
