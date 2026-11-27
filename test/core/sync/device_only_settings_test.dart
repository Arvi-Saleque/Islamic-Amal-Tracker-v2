import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/core/auth/data/local_account_data_cleanup_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/device_only_settings.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/daily_limits.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/focus_lock.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/salah_lock.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/sleep_lock.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/time_picker/time_picker_style_controller.dart';

/// The theme, the locks and the other phone settings stay on the phone
/// where they were set (user's decision, 2026-11-27): not pushed, not taken
/// from the server, kept on sign-out.
void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late SettingsRepository settings;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    await deviceIdService.getOrCreateDeviceId();
    settings = SettingsRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
      deviceIdService: deviceIdService,
      currentUserIdReader: () async => 'user-1',
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('the keys match the ones the features write', () {
    for (final key in [
      appThemeSettingKey,
      timePickerStyleSettingKey,
      salahLockSettingKey,
      focusLockSettingKey,
      sleepLockSettingKey,
      dailyLimitSettingKey,
    ]) {
      expect(isDeviceOnlySetting(key), isTrue, reason: key);
    }
    expect(isDeviceOnlySetting('profile.gender'), isFalse);
  });

  test('a lock or the theme is saved here only, even signed in', () async {
    await settings.setSettingValue(salahLockSettingKey, '{"enabled":true}');
    await settings.setSettingValue(appThemeSettingKey, 'iam_dark');

    expect(await outboxDao.getPendingOperations(), isEmpty);
    final rows = await database.select(database.appSettings).get();
    expect(
      rows.every((row) => row.syncStatus == SyncRecordStatuses.localOnly),
      isTrue,
    );
  });

  test('another phone\'s lock is not taken from the server', () async {
    await Phase7SyncRemoteApplier(database).applyChanges([
      SyncPullChange(
        tableName: SyncTableNames.appSettings,
        remoteId: 'other-phone-lock',
        operation: SyncOperationType.upsert,
        serverVersion: 3,
        version: 1,
        deletedAt: null,
        payload: {
          'remote_id': 'other-phone-lock',
          'user_id': 'user-1',
          'key': salahLockSettingKey,
          'value': '{"enabled":true}',
          'created_at': '2026-11-20T10:00:00.000Z',
          'updated_at': '2026-11-26T10:00:00.000Z',
          'deleted_at': null,
          'version': 1,
        },
      ),
    ], lastSyncedAt: DateTime.utc(2026, 11, 27));

    expect(await settings.getSettingValue(salahLockSettingKey), isNull);
  });

  test('this phone\'s locks stay after sign-out', () {
    expect(isPhoneSettingKeptOnSignOut(salahLockSettingKey), isTrue);
    expect(isPhoneSettingKeptOnSignOut(dailyLimitSettingKey), isTrue);
  });
}
