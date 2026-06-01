import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_contracts.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class ReadingSyncMapper implements SyncPayloadMapper<ReadingLog> {
  const ReadingSyncMapper();

  @override
  Map<String, dynamic> toPayload(
    ReadingLog row, {
    String? trackerItemRemoteId,
  }) {
    return {
      'remote_id': row.remoteId,
      'user_id': row.userId,
      'created_at': row.createdAt.toIso8601String(),
      'updated_at': row.updatedAt.toIso8601String(),
      'deleted_at': row.deletedAt?.toIso8601String(),
      'version': row.version,
      'source_device_id': row.sourceDeviceId,

      'tracker_item_id': trackerItemRemoteId ?? row.trackerItemId,
      'tracker_item_local_id': row.trackerItemId,
      'tracker_item_remote_id': trackerItemRemoteId,
      'log_date': row.logDate.toIso8601String(),
      'logged_at': row.loggedAt?.toIso8601String(),
      'completed_at': row.completedAt?.toIso8601String(),
      'reading_type': row.readingType,
      'target_value': row.targetValue,
      'completed_value': row.completedValue,
      'unit': row.unit,
      'source_name': row.sourceName,
      'start_reference': row.startReference,
      'end_reference': row.endReference,
      'duration_minutes': row.durationMinutes,
      'note': row.note,
    };
  }

  Map<String, dynamic> itemToPayload(
    TrackerItem row, {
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

      'section': row.section,
      'category_id': categoryRemoteId ?? row.categoryId,
      'category_local_id': row.categoryId,
      'category_remote_id': categoryRemoteId,
      'title': row.title,
      'description': row.description,
      'tracker_type': row.trackerType,
      'target_value': row.targetValue,
      'unit': row.unit,
      'icon_key': row.iconKey,
      'color_token': row.colorToken,
      'sort_order': row.sortOrder,
      'is_default': row.isDefault,
      'is_favorite': row.isFavorite,
      'is_archived': row.isArchived,
      'reminder_enabled': row.reminderEnabled,
      'routine_slot': row.routineSlot,
      'metadata_json': row.metadataJson,
    };
  }
}
