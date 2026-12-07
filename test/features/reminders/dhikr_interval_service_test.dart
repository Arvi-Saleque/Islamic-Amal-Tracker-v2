import 'dart:convert';
import 'dart:ui';

import 'package:drift/drift.dart' show Value;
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

  Map<String, dynamic> nativeRule(DhikrIntervalKind kind) {
    final push = calls.lastWhere((c) => c.method == 'setDhikrIntervalConfig');
    final config =
        jsonDecode((push.arguments as Map)['config'] as String) as Map;
    return Map<String, dynamic>.from(
      (config['rules'] as List).firstWhere((r) => r['kind'] == kind.id) as Map,
    );
  }

  test(
    'a new install or an upgrade arms both reminders with the defaults',
    () async {
      await service.pushToNative();

      for (final kind in DhikrIntervalKind.values) {
        final rule = nativeRule(kind);
        expect(rule['enabled'], isTrue, reason: kind.id);
        expect(rule['intervalMinutes'], 30);
        expect(rule['endMinute'], 22 * 60);
        expect(rule['audio'], isTrue);
        expect(rule['fullScreen'], isTrue);
        expect(rule['countPerTap'], 11);
        // No item yet: "Recited" carries a placeholder, resolved when used.
        expect(rule['trackerItemId'], dhikrIntervalPendingItemId(kind));
      }

      // Nothing is written at startup, so a restore or the first pull can
      // still bring the user's own settings and items.
      final settings = await database.select(database.appSettings).get();
      expect(
        settings.where((row) => row.key.startsWith('dhikr_interval')),
        isEmpty,
      );
      expect(await tracker.getItems(TrackerSection.dhikr), isEmpty);
    },
  );

  test('"Recited" before any item exists makes the item once', () async {
    final placeholder = dhikrIntervalPendingItemId(DhikrIntervalKind.durood);

    final first = await service.resolvePendingTrackerItemId(placeholder);
    final second = await service.resolvePendingTrackerItemId(placeholder);

    expect(first, isNotNull);
    expect(second, first);
    expect(await tracker.getItems(TrackerSection.dhikr), hasLength(1));
    expect(
      await service.resolvePendingTrackerItemId('not-a-placeholder'),
      isNull,
    );

    await service.pushToNative();
    expect(nativeRule(DhikrIntervalKind.durood)['trackerItemId'], first);
  });

  test('a stored OFF or custom setting is kept', () async {
    await service.save(
      const DhikrIntervalSettings(
        kind: DhikrIntervalKind.durood,
        enabled: false,
        intervalMinutes: 90,
        audio: false,
        fullScreen: false,
      ),
    );

    final durood = await service.read(DhikrIntervalKind.durood);
    final istighfar = await service.read(DhikrIntervalKind.istighfar);
    expect(durood.enabled, isFalse);
    expect(durood.intervalMinutes, 90);
    expect(durood.audio, isFalse);
    expect(durood.fullScreen, isFalse);
    expect(istighfar.enabled, isTrue);
    expect(istighfar.intervalMinutes, 30);

    await service.pushToNative();
    expect(nativeRule(DhikrIntervalKind.durood)['enabled'], isFalse);
  });

  test('turning on creates a durood tracker item and arms native', () async {
    final saved = await service.save(
      const DhikrIntervalSettings(
        kind: DhikrIntervalKind.durood,
        enabled: true,
      ),
    );

    expect(saved.trackerItemId, isNotNull);
    final items = await tracker.getItems(TrackerSection.dhikr);
    // The synced setting stores the remote id; native gets this phone's id.
    final item = items.singleWhere((i) => i.remoteId == saved.trackerItemId);
    expect(item.id, isNot(item.remoteId));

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
    expect(durood['trackerItemId'], item.id);
    // Bangla digits in the button text.
    expect((config['labels'] as Map)['duroodDone'], contains('১১'));
  });

  test('an existing onboarding item is reused, not duplicated', () async {
    final first = await service.save(
      const DhikrIntervalSettings(
        kind: DhikrIntervalKind.istighfar,
        enabled: true,
      ),
    );
    await service.save(
      const DhikrIntervalSettings(kind: DhikrIntervalKind.istighfar),
    );
    final again = await service.save(
      const DhikrIntervalSettings(
        kind: DhikrIntervalKind.istighfar,
        enabled: true,
      ),
    );
    expect(again.trackerItemId, first.trackerItemId);
    final items = await tracker.getItems(TrackerSection.dhikr);
    expect(items.length, 1);
  });

  test(
    'a setting synced from another phone points at this phone\'s item',
    () async {
      final saved = await service.save(
        const DhikrIntervalSettings(
          kind: DhikrIntervalKind.durood,
          enabled: true,
        ),
      );
      final item = (await tracker.getItems(
        TrackerSection.dhikr,
      )).singleWhere((i) => i.remoteId == saved.trackerItemId);

      // A restore or pull creates the item with id = remote id.
      await (database.update(database.trackerItems)
            ..where((row) => row.id.equals(item.id)))
          .write(TrackerItemsCompanion(id: Value(item.remoteId)));
      calls.clear();
      await service.pushToNative();

      final push = calls.lastWhere((c) => c.method == 'setDhikrIntervalConfig');
      final config =
          jsonDecode((push.arguments as Map)['config'] as String) as Map;
      final durood = (config['rules'] as List).firstWhere(
        (r) => r['kind'] == 'durood',
      );
      expect(durood['trackerItemId'], item.remoteId);
    },
  );

  test(
    'an old setting with a local id still works and moves to the remote id',
    () async {
      final saved = await service.save(
        const DhikrIntervalSettings(
          kind: DhikrIntervalKind.durood,
          enabled: true,
        ),
      );
      final item = (await tracker.getItems(
        TrackerSection.dhikr,
      )).singleWhere((i) => i.remoteId == saved.trackerItemId);

      final again = await service.save(saved.copyWith(trackerItemId: item.id));
      expect(again.trackerItemId, item.remoteId);
    },
  );

  test('an archived item is not sent to native', () async {
    final saved = await service.save(
      const DhikrIntervalSettings(
        kind: DhikrIntervalKind.durood,
        enabled: true,
      ),
    );
    final item = (await tracker.getItems(
      TrackerSection.dhikr,
    )).singleWhere((i) => i.remoteId == saved.trackerItemId);
    await tracker.archiveTrackerItem(item.id);
    calls.clear();

    await service.pushToNative();

    final push = calls.lastWhere((c) => c.method == 'setDhikrIntervalConfig');
    final config =
        jsonDecode((push.arguments as Map)['config'] as String) as Map;
    final durood = (config['rules'] as List).firstWhere(
      (r) => r['kind'] == 'durood',
    );
    // "Recited" then makes a new item when it is used.
    expect(
      durood['trackerItemId'],
      dhikrIntervalPendingItemId(DhikrIntervalKind.durood),
    );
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

  test('a change in Settings drops that kind\'s "Not today", other pushes '
      'keep it', () async {
    await service.pushToNative();
    final plain = calls.lastWhere((c) => c.method == 'setDhikrIntervalConfig');
    expect((plain.arguments as Map).containsKey('resumeKinds'), isFalse);

    await service.save(
      const DhikrIntervalSettings(
        kind: DhikrIntervalKind.istighfar,
        enabled: true,
      ),
    );
    final saved = calls.lastWhere((c) => c.method == 'setDhikrIntervalConfig');
    expect((saved.arguments as Map)['resumeKinds'], ['istighfar']);

    expect(await service.resumeToday(), isTrue);
    expect(calls.last.method, 'resumeDhikrIntervalToday');
  });

  test('status reads the next reminder and the paused kinds', () {
    final status = DhikrIntervalStatus.fromNative({
      'nextFire': DateTime(2026, 11, 3, 5, 48).millisecondsSinceEpoch,
      'paused': ['durood', 'istighfar', 'unknown'],
    });
    expect(status.nextFire, DateTime(2026, 11, 3, 5, 48));
    expect(status.paused, {
      DhikrIntervalKind.durood,
      DhikrIntervalKind.istighfar,
    });

    final empty = DhikrIntervalStatus.fromNative(null);
    expect(empty.nextFire, isNull);
    expect(empty.paused, isEmpty);
    expect(DhikrIntervalStatus.fromNative({'nextFire': null}).paused, isEmpty);
  });

  group('one Durood/Istighfar card (2026-12-07)', () {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final yesterday = day.subtract(const Duration(days: 1));

    Future<String> card(String title, {String? key}) async {
      final category = await tracker.createCategory(
        section: TrackerSection.dhikr,
        name: 'Durood',
        iconKey: 'repeat',
        colorToken: 'dhikr',
      );
      return tracker.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: category,
        title: title,
        trackerType: TrackerType.counter,
        targetValue: 100,
        unit: 'count',
        iconKey: 'repeat',
        colorToken: 'dhikr',
        metadataJson: key == null ? null : jsonEncode({'key': key}),
      );
    }

    Future<List<DhikrLog>> logsOf(String itemId) => (database.select(
      database.dhikrLogs,
    )..where((log) => log.trackerItemId.equals(itemId))).get();

    test('the preset\'s "দরুদ শরিফ" is used, no second card', () async {
      final preset = await card('দরুদ শরিফ');
      final saved = await service.save(
        const DhikrIntervalSettings(
          kind: DhikrIntervalKind.durood,
          enabled: true,
        ),
      );
      final items = await tracker.getItems(TrackerSection.dhikr);
      expect(items.map((item) => item.id), [preset]);
      expect(saved.trackerItemId, items.single.remoteId);
    });

    test('the Astaghfirullah of the challenge is used too', () async {
      final own = await card('আস্তাগফিরুল্লাহ', key: 'astaghfirullah');
      await service.save(
        const DhikrIntervalSettings(
          kind: DhikrIntervalKind.istighfar,
          enabled: true,
        ),
      );
      final items = await tracker.getItems(TrackerSection.dhikr);
      expect(items.map((item) => item.id), [own]);
    });

    test('a card the reminder made goes into the user\'s card', () async {
      final made = await service.save(
        const DhikrIntervalSettings(
          kind: DhikrIntervalKind.durood,
          enabled: true,
        ),
      );
      final extra = (await tracker.getItems(TrackerSection.dhikr)).single;
      expect(made.trackerItemId, extra.remoteId);
      await tracker.addDhikrCount(
        trackerItemId: extra.id,
        date: day,
        amount: 25,
        fromReminder: true,
      );
      await tracker.addDhikrCount(
        trackerItemId: extra.id,
        date: yesterday,
        amount: 7,
        fromReminder: true,
      );
      final preset = await card('দরুদ শরিফ');
      await tracker.addDhikrCount(trackerItemId: preset, date: day, amount: 40);

      await service.pushToNative();
      // A second push changes nothing: no day is counted twice.
      await service.pushToNative();

      final items = await tracker.getItems(TrackerSection.dhikr);
      expect(items.map((item) => item.id), [preset]);
      final logs = await logsOf(preset);
      final todayLog = logs.singleWhere((log) => log.logDate == day);
      expect(todayLog.completedCount, 65);
      expect(DhikrLogCounts.of(todayLog).sessionCounts['reminder'], 25);
      expect(
        logs.singleWhere((log) => log.logDate == yesterday).completedCount,
        7,
      );
      // Hidden, not deleted, and its counts moved (none left there).
      final hidden = await (database.select(
        database.trackerItems,
      )..where((row) => row.id.equals(extra.id))).getSingle();
      expect(hidden.isArchived, isTrue);
      // Gone from every day of the Dhikr page (it lists a day's items by
      // deleted_at), the row kept.
      expect(hidden.deletedAt, hidden.createdAt);
      final shown = await tracker
          .watchItems(TrackerSection.dhikr, forDate: day)
          .first;
      expect(shown.map((item) => item.id), [preset]);
      final before = await tracker
          .watchItems(TrackerSection.dhikr, forDate: yesterday)
          .first;
      expect(before.map((item) => item.id), isNot(contains(extra.id)));
      final left = await logsOf(extra.id);
      expect(left.fold<int>(0, (sum, log) => sum + log.completedCount), 0);
      // The reminder now counts into the user's card.
      final settings = await service.read(DhikrIntervalKind.durood);
      expect(settings.trackerItemId, items.single.remoteId);
      expect(nativeRule(DhikrIntervalKind.durood)['trackerItemId'], preset);
    });

    test('a card an earlier build only archived is hidden too', () async {
      final made = await service.save(
        const DhikrIntervalSettings(
          kind: DhikrIntervalKind.durood,
          enabled: true,
        ),
      );
      final extra = (await tracker.getItems(TrackerSection.dhikr)).single;
      expect(made.trackerItemId, extra.remoteId);
      await (database.update(
        database.trackerItems,
      )..where((row) => row.id.equals(extra.id))).write(
        TrackerItemsCompanion(
          isArchived: const Value(true),
          metadataJson: Value(jsonEncode({'merged_into': 'x'})),
        ),
      );
      await service.pushToNative();
      final row = await (database.select(
        database.trackerItems,
      )..where((r) => r.id.equals(extra.id))).getSingle();
      expect(row.deletedAt, row.createdAt);
    });

    test('a dhikr the user named stays apart', () async {
      final own = await card('দরুদে ইবরাহিম');
      await service.save(
        const DhikrIntervalSettings(
          kind: DhikrIntervalKind.durood,
          enabled: true,
        ),
      );
      await service.pushToNative();
      final items = await tracker.getItems(TrackerSection.dhikr);
      expect(items.length, 2);
      expect(items.map((item) => item.id), contains(own));
    });

    test('isDhikrIntervalItem knows the app\'s cards only', () {
      TrackerItem item(String title, [String? key]) => TrackerItem(
        id: title,
        remoteId: title,
        section: 'dhikr',
        categoryId: 'c',
        title: title,
        trackerType: 'counter',
        iconKey: 'repeat',
        colorToken: 'dhikr',
        sortOrder: 1,
        isDefault: false,
        isFavorite: false,
        isArchived: false,
        reminderEnabled: false,
        metadataJson: key == null ? null : jsonEncode({'key': key}),
        syncStatus: 'pending',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        version: 1,
      );
      const durood = DhikrIntervalKind.durood;
      const istighfar = DhikrIntervalKind.istighfar;
      expect(isDhikrIntervalItem(durood, item('দরুদ শরিফ')), isTrue);
      expect(isDhikrIntervalItem(durood, item('Durood Shareef')), isTrue);
      expect(isDhikrIntervalItem(durood, item('দরুদ')), isTrue);
      expect(
        isDhikrIntervalItem(durood, item('x', 'dhikr_quran_durood_100')),
        isTrue,
      );
      expect(isDhikrIntervalItem(durood, item('দরুদে ইবরাহিম')), isFalse);
      expect(isDhikrIntervalItem(istighfar, item('আস্তাগফিরুল্লাহ')), isTrue);
      expect(
        isDhikrIntervalItem(istighfar, item('সাইয়্যেদুল ইস্তিগফার')),
        isFalse,
      );
      expect(dhikrIntervalKindOf(item('Astaghfirullah')), istighfar);
    });
  });
}
