import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/bootstrap_restore_table_mapper.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

void main() {
  group('BootstrapRestoreTableMapper', () {
    const mapper = BootstrapRestoreTableMapper();

    test('app_settings payload maps correctly', () {
      final change = mapper.appSettingChange(
        _settingRow(userId: _userId, lastSyncedAt: _lastSyncedAt),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.tableName, SyncTableNames.appSettings);
      expect(change.remoteId, _settingRemoteId);
      expect(change.version, 3);
      expect(change.serverVersion, 10);
      expect(change.payload['remote_id'], _settingRemoteId);
      expect(change.payload['user_id'], _userId);
      expect(change.payload['key'], 'app.theme');
      expect(change.payload['value'], 'iamLight');
      expect(change.payload['created_at'], _createdAt.toIso8601String());
      expect(change.payload['updated_at'], _updatedAt.toIso8601String());
      expect(change.payload['source_device_id'], _deviceId);
      expect(change.payload['last_synced_at'], _lastSyncedAt.toIso8601String());
    });

    test('tracker_categories payload maps correctly', () {
      final change = mapper.trackerCategoryChange(
        _categoryRow(userId: _userId),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.tableName, SyncTableNames.trackerCategories);
      expect(change.remoteId, _categoryRemoteId);
      expect(change.version, 4);
      expect(change.payload['remote_id'], _categoryRemoteId);
      expect(change.payload['user_id'], _userId);
      expect(change.payload['section'], TrackerSection.dailyAmal.value);
      expect(change.payload['name'], 'Remote category');
      expect(change.payload['icon_key'], 'school');
      expect(change.payload['color_token'], 'amal');
      expect(change.payload['is_archived'], isFalse);
    });

    test('tracker_items payload maps correctly with category relationship', () {
      final change = mapper.trackerItemChange(
        _itemRow(userId: _userId),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.tableName, SyncTableNames.trackerItems);
      expect(change.remoteId, _itemRemoteId);
      expect(change.version, 5);
      expect(change.payload['remote_id'], _itemRemoteId);
      expect(change.payload['category_id'], _categoryRemoteId);
      expect(change.payload['category_remote_id'], _categoryRemoteId);
      expect(change.payload['title'], 'Remote item');
      expect(change.payload['tracker_type'], TrackerType.boolean.value);
    });

    test('daily_amal_logs payload maps tracker item remote relationship', () {
      final change = mapper.dailyAmalLogChange(
        _dailyAmalLogRow(userId: _userId),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.tableName, SyncTableNames.dailyAmalLogs);
      expect(change.remoteId, _dailyLogRemoteId);
      expect(change.version, 6);
      expect(change.payload['remote_id'], _dailyLogRemoteId);
      expect(change.payload['tracker_item_id'], _itemRemoteId);
      expect(change.payload['tracker_item_remote_id'], _itemRemoteId);
      expect(change.payload['tracker_item_local_id'], _itemRemoteId);
      expect(change.payload['local_date'], _logDate.toIso8601String());
      expect(change.payload['completed_value'], 1);
      expect(change.payload['is_completed'], isTrue);
    });

    test('daily_amal_logs rejects local tracker item relationship IDs', () {
      expect(
        () => mapper.dailyAmalLogChange(
          _dailyAmalLogRow(trackerItemRemoteId: 'local-item-id'),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        throwsFormatException,
      );
    });

    test('dhikr_logs payload maps dhikr item remote relationship', () {
      final change = mapper.dhikrLogChange(
        _dhikrLogRow(userId: _userId),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.tableName, SyncTableNames.dhikrLogs);
      expect(change.remoteId, _dhikrLogRemoteId);
      expect(change.version, 7);
      expect(change.payload['remote_id'], _dhikrLogRemoteId);
      expect(change.payload['dhikr_item_id'], _dhikrItemRemoteId);
      expect(change.payload['dhikr_item_remote_id'], _dhikrItemRemoteId);
      expect(change.payload['dhikr_item_local_id'], _dhikrItemRemoteId);
      expect(change.payload['tracker_item_id'], _dhikrItemRemoteId);
      expect(change.payload['tracker_item_remote_id'], _dhikrItemRemoteId);
      expect(change.payload['local_date'], _logDate.toIso8601String());
      expect(change.payload['completed_count'], 33);
      expect(change.payload['current_count'], 33);
      expect(change.payload['target_count'], 99);
    });

    test('dhikr_logs rejects local dhikr item relationship IDs', () {
      expect(
        () => mapper.dhikrLogChange(
          _dhikrLogRow(dhikrItemRemoteId: 'local-dhikr-item-id'),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        throwsFormatException,
      );
    });

    test('reminder_categories payload maps correctly', () {
      final change = mapper.reminderCategoryChange(
        _reminderCategoryRow(userId: _userId),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.tableName, SyncTableNames.reminderCategories);
      expect(change.remoteId, _reminderCategoryRemoteId);
      expect(change.version, 8);
      expect(change.payload['remote_id'], _reminderCategoryRemoteId);
      expect(change.payload['name'], 'Custom restore reminders');
      expect(change.payload['icon_key'], 'alarm');
      expect(change.payload['color_token'], 'reminder');
    });

    test('reminder_rules payload maps category remote relationship', () {
      final change = mapper.reminderRuleChange(
        _reminderRuleRow(userId: _userId),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.tableName, SyncTableNames.reminderRules);
      expect(change.remoteId, _reminderRuleRemoteId);
      expect(change.version, 9);
      expect(change.payload['remote_id'], _reminderRuleRemoteId);
      expect(change.payload['category_id'], _reminderCategoryRemoteId);
      expect(change.payload['category_remote_id'], _reminderCategoryRemoteId);
      expect(
        change.payload['reminder_category_remote_id'],
        _reminderCategoryRemoteId,
      );
      expect(change.payload['category_local_id'], _reminderCategoryRemoteId);
      expect(change.payload['target_type'], ReminderTargetType.custom.value);
      expect(
        change.payload['schedule_type'],
        ReminderScheduleType.fixedTime.value,
      );
    });

    test('reminder_rules rejects local category relationship IDs', () {
      expect(
        () => mapper.reminderRuleChange(
          _reminderRuleRow(categoryRemoteId: 'local-reminder-category-id'),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        throwsFormatException,
      );
    });

    test('deletedAt and version are preserved', () {
      final deletedAt = DateTime.utc(2026, 6, 1, 6);

      final change = mapper.trackerCategoryChange(
        _categoryRow(deletedAt: deletedAt, version: 17),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.deletedAt, deletedAt);
      expect(change.version, 17);
      expect(change.payload['deleted_at'], deletedAt.toIso8601String());
      expect(change.payload['version'], 17);
      expect(change.payload['is_archived'], isTrue);
    });

    test('injects authenticated userId when server row omits user_id', () {
      final change = mapper.appSettingChange(
        _settingRow(),
        authenticatedUserId: _userId,
        deviceId: _deviceId,
      );

      expect(change.payload['user_id'], _userId);
    });

    test('rejects mismatched server user_id', () {
      expect(
        () => mapper.appSettingChange(
          _settingRow(userId: _otherUserId),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        throwsFormatException,
      );
    });

    test('malformed remoteId is rejected', () {
      expect(
        () => mapper.appSettingChange(
          _settingRow(remoteId: 'local-auto-id-1'),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        throwsFormatException,
      );
    });

    test('missing required fields are rejected', () {
      expect(
        () => mapper.appSettingChange(
          _settingRow()..remove('key'),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        throwsFormatException,
      );
      expect(
        () => mapper.trackerCategoryChange(
          _categoryRow()..remove('name'),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        throwsFormatException,
      );
      expect(
        () => mapper.trackerItemChange(
          _itemRow()..remove('title'),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        throwsFormatException,
      );
    });

    test('mapper output applies without creating outbox operations', () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final applier = Phase7SyncRemoteApplier(database);

      await applier.applyChanges([
        mapper.trackerCategoryChange(
          _categoryRow(),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        mapper.trackerItemChange(
          _itemRow(),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        mapper.dailyAmalLogChange(
          _dailyAmalLogRow(),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        mapper.dhikrItemChange(
          _itemRow(
            remoteId: _dhikrItemRemoteId,
            title: 'Remote dhikr',
            section: TrackerSection.dhikr.value,
            trackerType: TrackerType.counter.value,
          ),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        mapper.dhikrLogChange(
          _dhikrLogRow(),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        mapper.reminderCategoryChange(
          _reminderCategoryRow(),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
        mapper.reminderRuleChange(
          _reminderRuleRow(),
          authenticatedUserId: _userId,
          deviceId: _deviceId,
        ),
      ], lastSyncedAt: _lastSyncedAt);

      final categories = await database
          .select(database.trackerCategories)
          .get();
      final items = await database.select(database.trackerItems).get();
      final dailyLogs = await database.select(database.dailyAmalLogs).get();
      final dhikrLogs = await database.select(database.dhikrLogs).get();
      final reminderCategories = await database
          .select(database.reminderCategories)
          .get();
      final reminderRules = await database.select(database.reminderRules).get();
      final outbox = await database.select(database.syncOutbox).get();

      expect(categories.single.syncStatus, SyncRecordStatuses.synced);
      expect(categories.single.version, 4);
      expect(categories.single.lastSyncedAt?.toUtc(), _lastSyncedAt);
      expect(items, hasLength(2));
      final dailyItem = items.singleWhere(
        (item) => item.remoteId == _itemRemoteId,
      );
      final dhikrItem = items.singleWhere(
        (item) => item.remoteId == _dhikrItemRemoteId,
      );
      expect(dailyItem.categoryId, _categoryRemoteId);
      expect(dailyItem.syncStatus, SyncRecordStatuses.synced);
      expect(dailyItem.version, 5);
      expect(dhikrItem.section, TrackerSection.dhikr.value);
      expect(dailyLogs.single.trackerItemId, _itemRemoteId);
      expect(dailyLogs.single.isCompleted, isTrue);
      expect(dhikrLogs.single.trackerItemId, _dhikrItemRemoteId);
      expect(dhikrLogs.single.completedCount, 33);
      expect(reminderCategories.single.remoteId, _reminderCategoryRemoteId);
      expect(reminderRules.single.categoryId, reminderCategories.single.id);
      expect(outbox, isEmpty);
    });
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _otherUserId = '123e4567-e89b-42d3-a456-426614174098';
const _deviceId = '123e4567-e89b-42d3-a456-426614174001';
const _settingRemoteId = '30000000-0000-4000-8000-000000000010';
const _categoryRemoteId = '30000000-0000-4000-8000-000000000011';
const _itemRemoteId = '30000000-0000-4000-8000-000000000012';
const _dailyLogRemoteId = '30000000-0000-4000-8000-000000000013';
const _dhikrItemRemoteId = '30000000-0000-4000-8000-000000000014';
const _dhikrLogRemoteId = '30000000-0000-4000-8000-000000000015';
const _reminderCategoryRemoteId = '30000000-0000-4000-8000-000000000016';
const _reminderRuleRemoteId = '30000000-0000-4000-8000-000000000017';
final _createdAt = DateTime.utc(2026, 5, 30, 8);
final _updatedAt = DateTime.utc(2026, 6, 1, 9);
final _lastSyncedAt = DateTime.utc(2026, 6, 2, 10);
final _logDate = DateTime.utc(2026, 6, 3);

Map<String, dynamic> _settingRow({
  String remoteId = _settingRemoteId,
  String? userId,
  String key = 'app.theme',
  String value = 'iamLight',
  int version = 3,
  DateTime? deletedAt,
  DateTime? lastSyncedAt,
}) {
  final row = <String, dynamic>{
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 10,
    'key': key,
    'value': value,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
  if (userId != null) row['user_id'] = userId;
  return row;
}

Map<String, dynamic> _categoryRow({
  String remoteId = _categoryRemoteId,
  String? userId,
  String name = 'Remote category',
  int version = 4,
  DateTime? deletedAt,
}) {
  final row = <String, dynamic>{
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 11,
    'section': TrackerSection.dailyAmal.value,
    'name': name,
    'description': null,
    'icon_key': 'school',
    'color_token': 'amal',
    'sort_order': 1,
    'is_default': false,
    'is_archived': deletedAt != null,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
  if (userId != null) row['user_id'] = userId;
  return row;
}

Map<String, dynamic> _itemRow({
  String remoteId = _itemRemoteId,
  String? userId,
  String title = 'Remote item',
  String section = 'daily_amal',
  String trackerType = 'boolean',
  int version = 5,
  DateTime? deletedAt,
}) {
  final row = <String, dynamic>{
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 12,
    'section': section,
    'category_remote_id': _categoryRemoteId,
    'category_id': _categoryRemoteId,
    'title': title,
    'description': null,
    'tracker_type': trackerType,
    'target_value': null,
    'unit': null,
    'icon_key': 'checklist',
    'color_token': 'amal',
    'sort_order': 1,
    'is_default': false,
    'is_favorite': false,
    'is_archived': deletedAt != null,
    'reminder_enabled': false,
    'routine_slot': null,
    'metadata_json': null,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
  if (userId != null) row['user_id'] = userId;
  return row;
}

Map<String, dynamic> _dhikrLogRow({
  String remoteId = _dhikrLogRemoteId,
  String dhikrItemRemoteId = _dhikrItemRemoteId,
  String? userId,
  int version = 7,
  DateTime? deletedAt,
}) {
  final row = <String, dynamic>{
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 14,
    'dhikr_item_id': dhikrItemRemoteId,
    'dhikr_item_remote_id': dhikrItemRemoteId,
    'tracker_item_id': dhikrItemRemoteId,
    'tracker_item_remote_id': dhikrItemRemoteId,
    'local_date': _logDate.toIso8601String(),
    'log_date': _logDate.toIso8601String(),
    'target_count': 99,
    'completed_count': 33,
    'current_count': 33,
    'session_count': 4,
    'logged_at': _updatedAt.toIso8601String(),
    'completed_at': null,
    'is_completed': false,
    'note': 'restored dhikr count',
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
  if (userId != null) row['user_id'] = userId;
  return row;
}

Map<String, dynamic> _dailyAmalLogRow({
  String remoteId = _dailyLogRemoteId,
  String trackerItemRemoteId = _itemRemoteId,
  String? userId,
  int version = 6,
  DateTime? deletedAt,
}) {
  final row = <String, dynamic>{
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 13,
    'tracker_item_id': trackerItemRemoteId,
    'tracker_item_remote_id': trackerItemRemoteId,
    'local_date': _logDate.toIso8601String(),
    'completed_value': 1,
    'logged_at': _updatedAt.toIso8601String(),
    'completed_at': _updatedAt.toIso8601String(),
    'is_completed': true,
    'note': 'restored daily completion',
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
  if (userId != null) row['user_id'] = userId;
  return row;
}

Map<String, dynamic> _reminderCategoryRow({
  String remoteId = _reminderCategoryRemoteId,
  String? userId,
  int version = 8,
  DateTime? deletedAt,
}) {
  final row = <String, dynamic>{
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 15,
    'name': 'Custom restore reminders',
    'icon_key': 'alarm',
    'color_token': 'reminder',
    'is_default': false,
    'sort_order': 7,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
  if (userId != null) row['user_id'] = userId;
  return row;
}

Map<String, dynamic> _reminderRuleRow({
  String remoteId = _reminderRuleRemoteId,
  String categoryRemoteId = _reminderCategoryRemoteId,
  String? userId,
  int version = 9,
  DateTime? deletedAt,
}) {
  final row = <String, dynamic>{
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 16,
    'target_type': ReminderTargetType.custom.value,
    'target_id': 'restore_custom_reminder',
    'title': 'Restored reminder',
    'title_key': null,
    'description_key': null,
    'is_core': false,
    'can_disable': true,
    'delivery_mode': DeliveryMode.gentleBeep.value,
    'prayer_name': null,
    'fixed_time_minutes': 9 * 60,
    'offset_minutes': null,
    'repeat_days': '1,2,3,4,5,6,7',
    'snooze_policy': SnoozePolicy.disabled.value,
    'vibration_enabled': true,
    'sound_key': 'gentle',
    'schedule_type': ReminderScheduleType.fixedTime.value,
    'hour': 9,
    'minute': 0,
    'days_of_week': '1,2,3,4,5,6,7',
    'anchor_prayer': null,
    'anchor_offset': null,
    'tone': ReminderTone.gentle.value,
    'is_enabled': true,
    'note': 'restore note',
    'category_id': categoryRemoteId,
    'category_remote_id': categoryRemoteId,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
  if (userId != null) row['user_id'] = userId;
  return row;
}
