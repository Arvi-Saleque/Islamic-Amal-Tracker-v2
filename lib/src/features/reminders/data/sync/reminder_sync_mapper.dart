import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class ReminderSyncMapper {
  const ReminderSyncMapper();

  Map<String, dynamic> ruleToPayload(
    ReminderRule row, {
    String? categoryRemoteId,
  }) {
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
      'category_id': categoryRemoteId ?? row.categoryId,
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
}
