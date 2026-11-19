import 'dart:convert';
import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Reminder audit #8 (standard snooze), #9 (fallback buttons) and #12
/// (repeating payload).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late ReminderRepository repository;
  late ProviderContainer container;
  final nativeCalls = <MethodCall>[];
  final pluginCalls = <MethodCall>[];

  int? idOf(MethodCall call) {
    final args = call.arguments;
    if (args is Map) return (args['id'] as num?)?.toInt();
    if (args is num) return args.toInt();
    return null;
  }

  Iterable<MethodCall> pluginCancels(int id) =>
      pluginCalls.where((c) => c.method == 'cancel' && idOf(c) == id);

  setUp(() async {
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final idGenerator = IdGenerator();
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    repository = ReminderRepository(
      database: database,
      idGenerator: idGenerator,
      trackerRepository: buildTestTrackerRepository(
        database: database,
        idGenerator: idGenerator,
        outboxWriter: outboxWriter,
        deviceIdService: deviceIdService,
      ),
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    nativeCalls.clear();
    pluginCalls.clear();

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('iam/native_alarm'),
      (call) async {
        nativeCalls.add(call);
        switch (call.method) {
          case 'scheduleStandardWake':
          case 'cancelStandardWake':
          case 'cancelStandardWakesForRule':
          case 'cancelStrongAlarm':
          case 'cancelFullScreenReminder':
          case 'canScheduleExactAlarms':
            return true;
        }
        return null;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
        pluginCalls.add(call);
        if (call.method == 'initialize') return true;
        if (call.method == 'pendingNotificationRequests') return const [];
        return null;
      },
    );

    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        reminderRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() async {
    await database.close();
    container.dispose();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('iam/native_alarm'),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      null,
    );
  });

  Future<ReminderRule> gentleRule({List<int> days = const []}) =>
      repository.saveFixedTimeReminder(
        targetType: ReminderTargetType.custom,
        targetId: 'audit_low_${days.length}',
        title: 'Audit',
        hour: 9,
        minute: 15,
        daysOfWeek: days,
        deliveryMode: DeliveryMode.gentleBeep,
      );

  test('#8 a standard snooze rings once (no yearly repeat)', () async {
    final service = container.read(reminderNotificationServiceProvider);
    final rule = await gentleRule();
    final snoozeId = service.getSnoozeIdFor(rule.id);

    await service.scheduleSnooze(
      rule,
      DateTime.now().add(const Duration(minutes: 10)),
    );

    final call = pluginCalls.lastWhere(
      (c) => c.method == 'zonedSchedule' && idOf(c) == snoozeId,
    );
    expect((call.arguments as Map)['matchDateTimeComponents'], isNull);
  });

  test('#8 rescheduling an enabled rule keeps its snooze', () async {
    final service = container.read(reminderNotificationServiceProvider);
    final rule = await gentleRule();
    final snoozeId = service.getSnoozeIdFor(rule.id);

    await service.scheduleReminder(rule);

    expect(pluginCancels(snoozeId), isEmpty);
    final wakes = nativeCalls.lastWhere(
      (c) => c.method == 'cancelStandardWakesForRule',
    );
    expect((wakes.arguments as Map)['keepNotificationId'], snoozeId);
    final fullScreen = nativeCalls.lastWhere(
      (c) => c.method == 'cancelFullScreenReminder',
    );
    expect((fullScreen.arguments as Map)['keepSnoozed'], isTrue);
  });

  test('#8 cancelling or disabling a rule drops its snooze', () async {
    final service = container.read(reminderNotificationServiceProvider);
    final rule = await gentleRule();
    final snoozeId = service.getSnoozeIdFor(rule.id);

    await service.cancelReminder(rule);
    expect(pluginCancels(snoozeId), isNotEmpty);
    final fullScreen = nativeCalls.lastWhere(
      (c) => c.method == 'cancelFullScreenReminder',
    );
    expect((fullScreen.arguments as Map)['keepSnoozed'], isNull);

    pluginCalls.clear();
    await service.scheduleReminder(rule.copyWith(isEnabled: false));
    expect(pluginCancels(snoozeId), isNotEmpty);
  });

  test('#9 strong-mode plugin fallback has no dead action buttons', () {
    final service = container.read(reminderNotificationServiceProvider);
    final details = service.detailsForMode(
      deliveryMode: DeliveryMode.strongAlarm.value,
      targetType: ReminderTargetType.custom.value,
      targetId: 'x',
      scheduleType: ReminderScheduleType.fixedTime.value,
      categoryId: null,
      l10n: lookupAppLocalizations(const Locale('en')),
    );
    expect(details.actions, isNull);
  });

  ReminderOccurrenceMetadata? scheduledPayload(int id) {
    final call = pluginCalls.lastWhere(
      (c) => c.method == 'zonedSchedule' && idOf(c) == id,
    );
    final payload = (call.arguments as Map)['payload'] as String?;
    expect(jsonDecode(payload!), isA<Map>());
    return ReminderOccurrenceMetadata.tryDecodePayload(payload);
  }

  test('#12 daily and weekly payloads say they repeat', () async {
    final service = container.read(reminderNotificationServiceProvider);
    final daily = await gentleRule();
    await service.scheduleReminder(daily);
    expect(
      scheduledPayload(service.getNotificationIdFor(daily.id))?.repeat,
      reminderRepeatDaily,
    );

    final weekly = await gentleRule(days: const [DateTime.friday]);
    await service.scheduleReminder(weekly);
    expect(
      scheduledPayload(
        service.getNotificationIdFor(weekly.id) + DateTime.friday,
      )?.repeat,
      reminderRepeatWeekly,
    );
  });
}
