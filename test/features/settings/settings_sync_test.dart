import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late SyncOutboxWriter outboxWriter;
  late SyncDeviceIdService deviceIdService;
  late SettingsRepository settingsRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    outboxWriter = SyncOutboxWriter(outboxDao);
    deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    settingsRepository = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    await deviceIdService.getOrCreateDeviceId();
  });

  tearDown(() async {
    await database.close();
  });

  group('Settings Repository Sync & Transaction Tests', () {
    test('1. Updating locale/theme/settings updates local row and enqueues upsert outbox operation', () async {
      expect(await settingsRepository.getSettingValue('app.theme'), isNull);

      await settingsRepository.setSettingValue('app.theme', 'iam_dark');

      expect(await settingsRepository.getSettingValue('app.theme'), 'iam_dark');

      final ops = await outboxDao.getPendingOperations();
      expect(ops, hasLength(1));
      final op = ops.first;
      expect(op.recordTableName, 'app_settings');
      expect(op.operationType, 'upsert');
      expect(op.baseVersion, 0);

      final payload = jsonDecode(op.payloadJson);
      expect(payload['remote_id'], op.recordRemoteId);
      expect(payload['updated_at'], isNotNull);
      expect(payload['version'], 1);
      expect(payload['source_device_id'], isNotNull);
      expect(payload['key'], 'app.theme');
      expect(payload['value'], 'iam_dark');

      await settingsRepository.setSettingValue('app.theme', 'iam_light');

      final ops2 = await outboxDao.getPendingOperations();
      expect(ops2, hasLength(2));
      final op2 = ops2.last;
      expect(op2.baseVersion, 1);
      
      final payload2 = jsonDecode(op2.payloadJson);
      expect(payload2['version'], 2);
    });

    test('2. If enqueueUpsert throws, settings update rolls back completely', () async {
      try {
        await database.transaction(() async {
          await database.into(database.appSettings).insertOnConflictUpdate(
            AppSetting(
              key: 'app.theme',
              value: 'broken_state',
              remoteId: '123e4567-e89b-42d3-a456-426614174000',
              userId: null,
              syncStatus: 'pending',
              createdAt: DateTime.now().toUtc(),
              updatedAt: DateTime.now().toUtc(),
              version: 1,
              sourceDeviceId: 'device_id',
            ),
          );
          
          await outboxWriter.enqueueUpsert(
            tableName: ' ', 
            recordRemoteId: '123e4567-e89b-42d3-a456-426614174000',
            payloadJson: {'key': 'app.theme'},
            baseVersion: 0,
          );
        });
      } catch (_) {}

      expect(await settingsRepository.getSettingValue('app.theme'), isNull);
    });
  });
}
