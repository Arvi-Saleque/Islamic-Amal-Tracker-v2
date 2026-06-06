import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

class ReminderSyncMapper {
  const ReminderSyncMapper();

  Map<String, dynamic> ruleToPayload(
    ReminderRule row, {
    String? categoryRemoteId,
  }) {
    if (row.categoryId != null && categoryRemoteId == null) {
      throw ArgumentError.value(
        row.categoryId,
        'categoryRemoteId',
        'Reminder rule sync requires a stable category remote ID.',
      );
    }

    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'target_type': row.targetType,
      'target_id': row.targetId,
      'title': row.title,
      'title_key': row.titleKey,
      'description_key': row.descriptionKey,
      'is_core': row.isCore,
      'can_disable': row.canDisable,
      'delivery_mode': row.deliveryMode,
      'prayer_name': row.prayerName,
      'fixed_time_minutes': row.fixedTimeMinutes,
      'offset_minutes': row.offsetMinutes,
      'repeat_days': row.repeatDays,
      'snooze_policy': row.snoozePolicy,
      'vibration_enabled': row.vibrationEnabled,
      'sound_key': row.soundKey,
      'schedule_type': row.scheduleType,
      'hour': row.hour,
      'minute': row.minute,
      'days_of_week': row.daysOfWeek,
      'anchor_prayer': row.anchorPrayer,
      'anchor_offset': row.anchorOffset,
      'tone': row.tone,
      'is_enabled': row.isEnabled,
      'note': row.note,
      'category_id': categoryRemoteId,
      'category_local_id': row.categoryId,
      'category_remote_id': categoryRemoteId,
    };
  }

  Map<String, dynamic> categoryToPayload(ReminderCategory row) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'name': row.name,
      'icon_key': row.iconKey,
      'color_token': row.colorToken,
      'is_default': row.isDefault,
      'sort_order': row.sortOrder,
    };
  }

  ReminderCategoriesCompanion categoryPayloadToCompanion(
    Map<String, dynamic> payload,
  ) {
    final remoteId =
        _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id');
    if (remoteId == null) {
      throw FormatException(
        'Reminder category payload requires "remote_id" or "id".',
        payload,
      );
    }
    return ReminderCategoriesCompanion(
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')),
      name: Value(_requiredString(payload, 'name')),
      iconKey: Value(_stringValue(payload, 'icon_key')),
      colorToken: Value(_stringValue(payload, 'color_token')),
      isDefault: Value(_boolValue(payload, 'is_default') ?? false),
      sortOrder: Value(_intValue(payload, 'sort_order') ?? 0),
      syncStatus: const Value(SyncRecordStatuses.synced),
      createdAt: Value(_dateValue(payload, 'created_at')),
      updatedAt: Value(_dateValue(payload, 'updated_at')),
      deletedAt: Value(_optionalDate(payload, 'deleted_at')),
      version: Value(_intValue(payload, 'version') ?? 1),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')),
    );
  }

  ReminderRulesCompanion rulePayloadToCompanion(
    Map<String, dynamic> payload, {
    required String? categoryLocalId,
  }) {
    final remoteId =
        _stringValue(payload, 'remote_id') ?? _stringValue(payload, 'id');
    if (remoteId == null) {
      throw FormatException(
        'Reminder rule payload requires "remote_id" or "id".',
        payload,
      );
    }
    return ReminderRulesCompanion(
      remoteId: Value(remoteId),
      userId: Value(_stringValue(payload, 'user_id')),
      targetType: Value(_requiredString(payload, 'target_type')),
      targetId: Value(_requiredString(payload, 'target_id')),
      title: Value(_requiredString(payload, 'title')),
      titleKey: Value(_stringValue(payload, 'title_key')),
      descriptionKey: Value(_stringValue(payload, 'description_key')),
      isCore: Value(_boolValue(payload, 'is_core') ?? false),
      canDisable: Value(_boolValue(payload, 'can_disable') ?? true),
      deliveryMode: Value(
        _stringValue(payload, 'delivery_mode') ?? DeliveryMode.gentleBeep.value,
      ),
      prayerName: Value(_stringValue(payload, 'prayer_name')),
      fixedTimeMinutes: Value(_intValue(payload, 'fixed_time_minutes')),
      offsetMinutes: Value(_intValue(payload, 'offset_minutes')),
      repeatDays: Value(_stringValue(payload, 'repeat_days')),
      snoozePolicy: Value(
        _stringValue(payload, 'snooze_policy') ?? SnoozePolicy.disabled.value,
      ),
      vibrationEnabled: Value(_boolValue(payload, 'vibration_enabled') ?? true),
      soundKey: Value(_stringValue(payload, 'sound_key')),
      scheduleType: Value(
        _stringValue(payload, 'schedule_type') ??
            ReminderScheduleType.fixedTime.value,
      ),
      hour: Value(_intValue(payload, 'hour')),
      minute: Value(_intValue(payload, 'minute')),
      daysOfWeek: Value(_stringValue(payload, 'days_of_week')),
      anchorPrayer: Value(_stringValue(payload, 'anchor_prayer')),
      anchorOffset: Value(_intValue(payload, 'anchor_offset')),
      tone: Value(_stringValue(payload, 'tone') ?? ReminderTone.gentle.value),
      isEnabled: Value(_boolValue(payload, 'is_enabled') ?? true),
      note: Value(_stringValue(payload, 'note')),
      categoryId: Value(categoryLocalId),
      syncStatus: const Value(SyncRecordStatuses.synced),
      createdAt: Value(_dateValue(payload, 'created_at')),
      updatedAt: Value(_dateValue(payload, 'updated_at')),
      deletedAt: Value(_optionalDate(payload, 'deleted_at')),
      version: Value(_intValue(payload, 'version') ?? 1),
      sourceDeviceId: Value(_stringValue(payload, 'source_device_id')),
    );
  }

  String _requiredString(Map<String, dynamic> payload, String key) {
    final value = _stringValue(payload, key);
    if (value == null) {
      throw FormatException('Reminder payload requires "$key".', payload);
    }
    return value;
  }

  String? _stringValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return value.toString();
  }

  int? _intValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  bool? _boolValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is bool) return value;
    if (value is String) {
      return switch (value.toLowerCase()) {
        'true' => true,
        'false' => false,
        _ => null,
      };
    }
    return null;
  }

  DateTime _dateValue(Map<String, dynamic> payload, String key) {
    final value = _optionalDate(payload, key);
    if (value == null) {
      throw FormatException('Reminder payload requires "$key".', payload);
    }
    return value;
  }

  DateTime? _optionalDate(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is DateTime) return value.toUtc();
    if (value is String && value.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed.toUtc();
    }
    throw FormatException('Reminder payload field "$key" must be ISO time.');
  }
}
