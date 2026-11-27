import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/background_l10n_loader.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/locale_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

/// The app language stays on this phone: not pushed, not taken from the
/// server, not switched to the phone's language (Play review, 2026-11).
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
      // Signed in: ordinary settings are pushed.
      currentUserIdReader: () async => 'user-1',
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<AppSetting?> localeRow() => (database.select(
    database.appSettings,
  )..where((row) => row.key.equals(appLocaleSettingKey))).getSingleOrNull();

  SyncPullChange serverLocale({
    required String remoteId,
    required String value,
    SyncOperationType operation = SyncOperationType.upsert,
  }) {
    return SyncPullChange(
      tableName: SyncTableNames.appSettings,
      remoteId: remoteId,
      operation: operation,
      serverVersion: 9,
      version: 5,
      deletedAt: null,
      payload: {
        'remote_id': remoteId,
        'user_id': 'user-1',
        'key': appLocaleSettingKey,
        'value': value,
        'created_at': '2026-11-20T10:00:00.000Z',
        'updated_at': '2026-11-26T10:00:00.000Z',
        'deleted_at': null,
        'version': 5,
      },
    );
  }

  test('the language is saved on this phone only, even signed in', () async {
    await settings.setSettingValue('app.week_start', 'iam_dark');
    await settings.setSettingValue(appLocaleSettingKey, 'bn');

    final row = await localeRow();
    expect(row!.value, 'bn');
    expect(row.syncStatus, SyncRecordStatuses.localOnly);
    expect(row.userId, isNull);

    final ops = await outboxDao.getPendingOperations();
    expect(ops, hasLength(1), reason: 'only the other setting is pushed');
    expect(ops.single.payloadJson, contains('app.week_start'));
  });

  test('a server row does not change the language here', () async {
    await settings.setSettingValue(appLocaleSettingKey, 'bn');
    final local = (await localeRow())!;
    final applier = Phase7SyncRemoteApplier(database);
    final now = DateTime.utc(2026, 11, 27);

    // Another phone's row, then this row's own id coming back.
    await applier.applyChanges([
      serverLocale(remoteId: 'other-phone-row', value: 'en'),
    ], lastSyncedAt: now);
    await applier.applyChanges([
      serverLocale(remoteId: local.remoteId, value: 'en'),
    ], lastSyncedAt: now);
    await applier.applyChanges([
      serverLocale(
        remoteId: local.remoteId,
        value: 'en',
        operation: SyncOperationType.delete,
      ),
    ], lastSyncedAt: now);

    final rows = await (database.select(
      database.appSettings,
    )..where((row) => row.key.equals(appLocaleSettingKey))).get();
    expect(rows, hasLength(1));
    expect(rows.single.value, 'bn');
    expect(rows.single.deletedAt, isNull);
  });

  test('a server row is not taken on a phone with no choice', () async {
    await Phase7SyncRemoteApplier(database).applyChanges([
      serverLocale(remoteId: 'restored-row', value: 'en'),
    ], lastSyncedAt: DateTime.utc(2026, 11, 27));

    expect(await localeRow(), isNull);
  });

  test('after onboarding with no choice the app stays in Bangla', () async {
    await settings.setSettingValue('onboarding.completed', 'true');
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        settingsRepositoryProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(localeControllerProvider), defaultAppLocale);
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }

    expect(container.read(localeControllerProvider), defaultAppLocale);
    expect(
      await localeRow(),
      isNull,
      reason: 'the phone language is not saved',
    );
  });

  test('reminders ignore a cleared choice', () async {
    await settings.setSettingValue(appLocaleSettingKey, 'en');
    expect((await loadBackgroundL10n(database)).localeName, 'en');

    await settings.clearSettingValue(appLocaleSettingKey);
    expect((await loadBackgroundL10n(database)).localeName, 'bn');
  });
}
