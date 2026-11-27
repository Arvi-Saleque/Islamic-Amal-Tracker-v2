import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/data/onboarding_repository.dart';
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
    test('a cleared setting can be set again', () async {
      const key = 'prayer.day_excused.2026-11-07';
      await settingsRepository.setSettingValue(key, '1');
      await settingsRepository.clearSettingValue(key);
      expect(await settingsRepository.getSettingValue(key), isNull);

      await settingsRepository.setSettingValue(key, '1');
      expect(await settingsRepository.getSettingValue(key), '1');
      expect(await settingsRepository.watchSettingValue(key).first, '1');

      await settingsRepository.clearSettingValue(key);
      expect(await settingsRepository.watchSettingValue(key).first, isNull);
    });

    test(
      '1. Updating locale/theme/settings updates local row and enqueues upsert outbox operation',
      () async {
        expect(
          await settingsRepository.getSettingValue('app.week_start'),
          isNull,
        );

        await settingsRepository.setSettingValue('app.week_start', 'iam_dark');

        expect(
          await settingsRepository.getSettingValue('app.week_start'),
          'iam_dark',
        );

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
        expect(payload['key'], 'app.week_start');
        expect(payload['value'], 'iam_dark');

        await settingsRepository.setSettingValue('app.week_start', 'iam_light');

        final ops2 = await outboxDao.getPendingOperations();
        expect(ops2, hasLength(2));
        final op2 = ops2.last;
        expect(op2.baseVersion, 1);

        final payload2 = jsonDecode(op2.payloadJson);
        expect(payload2['version'], 2);
      },
    );

    test(
      '2. onboarding completed write enqueues app_settings outbox',
      () async {
        final onboardingRepository = OnboardingRepository(
          database: database,
          settingsRepository: settingsRepository,
        );

        await onboardingRepository.setCompleted(true);

        expect(
          await settingsRepository.getSettingValue(
            onboardingCompletedSettingKey,
          ),
          'true',
        );

        final ops = await outboxDao.getPendingOperations();
        expect(ops, hasLength(1));
        expect(ops.single.recordTableName, 'app_settings');
        expect(ops.single.operationType, 'upsert');

        final payload = jsonDecode(ops.single.payloadJson);
        expect(payload['key'], onboardingCompletedSettingKey);
        expect(payload['value'], 'true');
      },
    );

    test(
      '3. batch settings save rolls back if an outbox enqueue fails',
      () async {
        await settingsRepository.setSettingValue('app.week_start', 'iam_dark');
        final original = await (database.select(
          database.appSettings,
        )..where((row) => row.key.equals('app.week_start'))).getSingle();

        final throwingRepository = SettingsRepository(
          database: database,
          outboxWriter: _ThrowOnNthUpsertOutboxWriter(outboxDao, throwOn: 2),
          deviceIdService: deviceIdService,
        );

        await expectLater(
          throwingRepository.setSettingValuesAtomic({
            'app.week_start': 'iam_light',
            'app.text_scale': 'bn',
          }),
          throwsStateError,
        );

        final theme = await (database.select(
          database.appSettings,
        )..where((row) => row.key.equals('app.week_start'))).getSingle();
        final locale = await (database.select(
          database.appSettings,
        )..where((row) => row.key.equals('app.text_scale'))).getSingleOrNull();
        final ops = await outboxDao.getPendingOperations();

        expect(theme.value, original.value);
        expect(theme.version, original.version);
        expect(locale, isNull);
        expect(ops, hasLength(1));
      },
    );
  });
}

class _ThrowOnNthUpsertOutboxWriter extends SyncOutboxWriter {
  _ThrowOnNthUpsertOutboxWriter(super.outboxDao, {required this.throwOn});

  final int throwOn;
  int _upsertCount = 0;

  @override
  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) {
    _upsertCount += 1;
    if (_upsertCount == throwOn) {
      throw StateError('simulated settings outbox failure');
    }
    return super.enqueueUpsert(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
      payloadJson: payloadJson,
      baseVersion: baseVersion,
    );
  }
}
