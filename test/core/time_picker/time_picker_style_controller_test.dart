import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/enums/time_picker_style.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/time_picker/time_picker_style_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

void main() {
  group('TimePickerStyle storage', () {
    test('maps styles to stable storage keys', () {
      expect(TimePickerStyle.analog.storageKey, 'analog');
      expect(TimePickerStyle.digital.storageKey, 'digital');
    });

    test('defaults invalid or missing storage keys to analog', () {
      expect(fromStorageKey(null), TimePickerStyle.analog);
      expect(fromStorageKey('wrong'), TimePickerStyle.analog);
      expect(fromStorageKey('analog'), TimePickerStyle.analog);
      expect(fromStorageKey('digital'), TimePickerStyle.digital);
    });
  });

  group('TimePickerStyleSettingsRepository', () {
    late AppDatabase database;
    late TimePickerStyleSettingsRepository repository;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      final outboxDao = SyncOutboxDao(database);
      final outboxWriter = SyncOutboxWriter(outboxDao);
      final deviceIdService = SyncDeviceIdService(
        SyncMetadataDao(database),
        localStore: MemorySyncDeviceIdLocalStore(),
      );
      final settingsRepository = SettingsRepository(
        database: database,
        outboxWriter: outboxWriter,
        deviceIdService: deviceIdService,
      );
      await deviceIdService.getOrCreateDeviceId();
      repository = TimePickerStyleSettingsRepository(
        settingsRepository: settingsRepository,
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('returns analog when no preference is saved', () async {
      expect(await repository.getStyle(), TimePickerStyle.analog);
    });

    test('persists and reads the selected style', () async {
      await repository.setStyle(TimePickerStyle.digital);

      final setting = await (database.select(
        database.appSettings,
      )..where((row) => row.key.equals(timePickerStyleSettingKey))).getSingle();

      expect(setting.value, 'digital');
      expect(await repository.getStyle(), TimePickerStyle.digital);
    });

    test('returns analog when saved value is invalid', () async {
      await database
          .into(database.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              key: timePickerStyleSettingKey,
              value: 'not-a-style',
              updatedAt: Value(DateTime.now()),
            ),
          );

      expect(await repository.getStyle(), TimePickerStyle.analog);
    });
  });
}
