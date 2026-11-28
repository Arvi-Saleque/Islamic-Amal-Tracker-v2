import 'dart:convert';
import 'package:islamic_amal_tracker_v2/core/sync/domain/item_metadata_sync.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

class TrackerSyncMapper {
  const TrackerSyncMapper();

  Map<String, dynamic> categoryToPayload(TrackerCategory row) {
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'section': row.section,
      'name': row.name,
      'description': row.description,
      'icon_key': row.iconKey,
      'color_token': row.colorToken,
      'sort_order': row.sortOrder,
      'is_default': row.isDefault,
      'is_archived': row.isArchived,
    };
  }

  Map<String, dynamic> itemToPayload(
    TrackerItem row, {
    String? categoryRemoteId,
  }) {
    return {
      'remote_id': row.remoteId,
      'created_at': row.createdAt.toUtc().toIso8601String(),
      'updated_at': row.updatedAt.toUtc().toIso8601String(),
      'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      'version': row.version,

      'section': row.section,
      'category_id': categoryRemoteId ?? row.categoryId,
      'category_local_id': row.categoryId,
      'category_remote_id': categoryRemoteId,
      'title': row.title,
      'description': row.description,
      'tracker_type': row.trackerType,
      'target_count': row.targetValue?.toInt(),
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
      // Older builds read the metadata from here; it is also sent whole
      // as metadata_json (ItemMetadataSync).
      'schedule_json': _decodeSchedule(row.metadataJson),
      'metadata_json': ItemMetadataSync.forPush(row.metadataJson),
    };
  }

  dynamic _decodeSchedule(String? jsonString) {
    if (jsonString == null || jsonString.trim().isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is Map || decoded is List) return decoded;
    } catch (_) {}
    return <String, dynamic>{};
  }
}
