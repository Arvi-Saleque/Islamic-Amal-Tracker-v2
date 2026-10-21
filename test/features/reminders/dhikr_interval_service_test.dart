import 'dart:convert';
import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_settings.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dhikr_interval_test');
  late AppDatabase database;
  late TrackerRepository tracker;
  late DhikrIntervalService service;
  final calls = <MethodCall>[];

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final metadataDao = SyncMetadataDao(database);
    final deviceIdService = SyncDeviceIdService(
      metadataDao,
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    tracker = buildTestTrackerRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    service = DhikrIntervalService(
      settingsRepository: SettingsRepository(
        database: database,
        outboxWriter: outboxWriter,
        deviceIdService: deviceIdService,
      ),
      trackerRepository: tracker,
      loadL10n: () async => lookupAppLocalizations(const Locale('bn')),
      channel: channel,
      isAndroid: true,
    );
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await database.close();
  });

  test('turning on creates a durood tracker item and arms native', () async {
    final saved = await service.save(
      const DhikrIntervalSettings(kind: DhikrIntervalKind.durood, enabled: true),
    );

    expect(saved.trackerItemId, isNotNull);
    final items = await tracker.getItems(TrackerSection.dhikr);
    expect(items.map((i) => i.id), contains(saved.trackerItemId));

    final stored = await service.read(DhikrIntervalKind.durood);
    expect(stored.enabled, isTrue);
    expect(stored.trackerItemId, saved.trackerItemId);

    final push = calls.lastWhere((c) => c.method == 'setDhikrIntervalConfig');
    final config =
        jsonDecode((push.arguments as Map)['config'] as String) as Map;
    final durood = (config['rules'] as List).firstWhere(
      (r) => r['kind'] == 'durood',
    );
    expect(durood['enabled'], isTrue);
    expect(durood['trackerItemId'], saved.trackerItemId);
    // Bangla digits in the button text.
    expect((config['labels'] as Map)['duroodDone'], contains('১১'));
  });

  test('an existing onboarding item is reused, not duplicated', () async {
    final first = await service.save(
      const DhikrIntervalSettings(kind: DhikrIntervalKind.istighfar, enabled: true),
    );
    await service.save(
      const DhikrIntervalSettings(kind: DhikrIntervalKind.istighfar),
    );
    final again = await service.save(
      const DhikrIntervalSettings(kind: DhikrIntervalKind.istighfar, enabled: true),
    );
    expect(again.trackerItemId, first.trackerItemId);
    final items = await tracker.getItems(TrackerSection.dhikr);
    expect(items.length, 1);
  });

  test('not on Android nothing is sent', () async {
    final offline = DhikrIntervalService(
      settingsRepository: SettingsRepository(
        database: database,
        outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
        deviceIdService: SyncDeviceIdService(
          SyncMetadataDao(database),
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
      ),
      trackerRepository: tracker,
      loadL10n: () async => lookupAppLocalizations(const Locale('en')),
      channel: channel,
      isAndroid: false,
    );
    expect(await offline.pushToNative(), isFalse);
    expect(calls, isEmpty);
  });
}
