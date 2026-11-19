import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Dismiss/Snooze on the strong alarm's notification buttons are queued by
/// native code. Older builds stored the raw intent action
/// ("com.amaltracker.app.ACTION_DISMISS") instead of "DISMISS"; both must be
/// recorded, or the alarm counts as ignored in the smart statistics.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late ReminderRepository repository;
  late ReminderNotificationService service;

  setUp(() {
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
    service = ReminderNotificationService(
      database: database,
      plugin: FlutterLocalNotificationsPlugin(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<String> queuedEvent(String action, String occurrenceId) async {
    final rule = await repository.saveFixedTimeReminder(
      targetType: ReminderTargetType.custom,
      targetId: 'native_event_test',
      title: 'Tahajjud',
      hour: 3,
      minute: 30,
      deliveryMode: DeliveryMode.strongAlarm,
    );
    final payload = ReminderNotificationService.payloadFor(
      rule,
      triggerAt: DateTime(2026, 10, 20, 3, 30),
      nativeAlarmId: occurrenceId,
      occurrenceId: occurrenceId,
    );
    return jsonEncode({
      'ruleId': rule.id,
      'occurrenceId': occurrenceId,
      'baseRuleId': rule.id,
      'action': action,
      'executedByNative': true,
      'timestampMillis': DateTime(2026, 10, 20, 3, 31).millisecondsSinceEpoch,
      'payload': payload,
    });
  }

  for (final action in ['DISMISS', 'com.amaltracker.app.ACTION_DISMISS']) {
    test('records a dismiss queued as "$action"', () async {
      await service.processPendingNativeEvents(
        await queuedEvent(action, 'occ_dismiss'),
      );

      final event = await database
          .select(database.smartReminderEvents)
          .getSingle();
      expect(event.id, 'occ_dismiss');
      expect(event.dismissedAt, isNotNull);
      expect(event.actionTaken, SmartReminderActionTaken.dismissed.value);
    });
  }

  for (final action in ['SNOOZE', 'com.amaltracker.app.ACTION_SNOOZE']) {
    test('records a snooze queued as "$action"', () async {
      await service.processPendingNativeEvents(
        await queuedEvent(action, 'occ_snooze'),
      );

      final event = await database
          .select(database.smartReminderEvents)
          .getSingle();
      expect(event.id, 'occ_snooze');
      expect(event.snoozedAt, isNotNull);
      expect(event.actionTaken, SmartReminderActionTaken.snoozed.value);
    });
  }
}
