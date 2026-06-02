import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late ReminderRepository repository;
  late ProviderContainer container;
  final List<MethodCall> nativeAlarmCalls = [];
  final List<MethodCall> localNotificationCalls = [];
  final List<Map<String, dynamic>> mockNativeAlarms = [];
  final List<Map<String, dynamic>> mockPendingNotifications = [];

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

    nativeAlarmCalls.clear();
    localNotificationCalls.clear();
    mockNativeAlarms.clear();
    mockPendingNotifications.clear();

    // Mock Method Channels
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
          MethodCall call,
        ) async {
          nativeAlarmCalls.add(call);
          if (call.method == 'scheduleStrongAlarm') {
            return true;
          }
          if (call.method == 'cancelStrongAlarm') {
            return true;
          }
          if (call.method == 'scheduleStandardWake') {
            return true;
          }
          if (call.method == 'cancelStandardWake') {
            return true;
          }
          if (call.method == 'cancelStandardWakesForRule') {
            return true;
          }
          if (call.method == 'getNativeAlarmDiagnostics') {
            return mockNativeAlarms;
          }
          return null;
        });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (MethodCall call) async {
            localNotificationCalls.add(call);
            if (call.method == 'initialize') {
              return true;
            }
            if (call.method == 'pendingNotificationRequests') {
              return mockPendingNotifications;
            }
            if (call.method == 'show' || call.method == 'zonedSchedule') {
              return null;
            }
            return null;
          },
        );

    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        reminderRepositoryProvider.overrideWithValue(repository),
        prayerTimeSettingsProvider.overrideWith((ref) {
          return Stream.value(
            const PrayerTimeSettings(
              latitude: 23.8103,
              longitude: 90.4125,
              calculationMethod: PrayerCalculationMethod.muslimWorldLeague,
              madhab: PrayerMadhab.hanafi,
              highLatitudeRule: HighLatitudeRule.middleOfNight,
            ),
          );
        }),
      ],
    );
  });

  tearDown(() async {
    await database.close();
    container.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('iam/native_alarm'),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          null,
        );
  });

  group('Custom Reminders Integration Tests', () {
    test(
      'custom fixed-time silent reminder schedules a notification',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        final rule = await repository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'custom_silent_test',
          title: 'Test Silent',
          hour: 10,
          minute: 0,
          daysOfWeek: const [1], // Monday
          deliveryMode: DeliveryMode.silentNotification,
        );

        mockPendingNotifications.add({
          'id': service.getNotificationIdFor(rule.id) + 1,
          'title': 'Test Silent',
          'body': 'Notification body',
          'payload': 'payload',
        });

        await service.scheduleReminder(rule);

        final isVerified = await service.verifyFixedTimeReminderScheduled(rule);
        expect(isVerified, isTrue);

        final wakeCalls = nativeAlarmCalls
            .where((call) => call.method == 'scheduleStandardWake')
            .toList(growable: false);
        expect(
          wakeCalls,
          hasLength(fixedStandardWakeScheduleWindowOccurrences),
        );
        final notificationIds = wakeCalls
            .map((call) => call.arguments['notificationId'] as int)
            .toSet();
        final occurrenceIds = wakeCalls
            .map((call) => call.arguments['occurrenceId'] as String)
            .toSet();
        final triggerMillis = wakeCalls
            .map((call) => call.arguments['scheduledTriggerMillis'] as int)
            .toSet();
        final requestCodes = wakeCalls
            .map((call) => call.arguments['nativeWakeRequestCode'] as int)
            .toSet();
        expect(notificationIds, hasLength(wakeCalls.length));
        expect(occurrenceIds, hasLength(wakeCalls.length));
        expect(triggerMillis, hasLength(wakeCalls.length));
        expect(requestCodes, hasLength(wakeCalls.length));

        final wakeCall = wakeCalls.first;
        final expectedFallbackNotificationId =
            service.getNotificationIdFor(rule.id) + DateTime.monday;
        expect(wakeCall.arguments['ruleId'], rule.id);
        expect(
          wakeCall.arguments['notificationId'],
          isNot(service.getNotificationIdFor(rule.id) + 1),
        );
        expect(
          wakeCall.arguments['fallbackNotificationId'],
          expectedFallbackNotificationId,
        );
        expect(wakeCall.arguments['title'], 'Test Silent');
        expect(
          wakeCall.arguments['deliveryMode'],
          DeliveryMode.silentNotification.value,
        );
        expect(
          wakeCall.arguments['channelId'],
          ReminderNotificationService.channelSoft,
        );
        expect(
          wakeCall.arguments['targetType'],
          ReminderTargetType.custom.value,
        );
        expect(wakeCall.arguments['targetId'], 'custom_silent_test');
        expect(
          wakeCall.arguments['scheduleType'],
          ReminderScheduleType.fixedTime.value,
        );
        expect(wakeCall.arguments['occurrenceId'], isNotEmpty);
        expect(wakeCall.arguments['scheduledTriggerMillis'], isA<int>());
        expect(wakeCall.arguments['nativeWakeRequestCode'], isA<int>());
        expect(
          wakeCall.arguments['nativeWakeRequestCode'],
          ReminderNotificationService.standardWakeRequestCode(
            ruleId: rule.id,
            notificationId: wakeCall.arguments['notificationId'] as int,
            scheduledTriggerMillis:
                wakeCall.arguments['scheduledTriggerMillis'] as int,
          ),
        );
      },
    );

    test(
      'custom fixed-time gentle reminder schedules on v6 default-sound channel',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        final rule = await repository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'custom_gentle_test',
          title: 'Test Gentle',
          hour: 12,
          minute: 30,
          daysOfWeek: const [2], // Tuesday
          deliveryMode: DeliveryMode.gentleBeep,
        );

        mockPendingNotifications.add({
          'id': service.getNotificationIdFor(rule.id) + 2,
          'title': 'Test Gentle',
          'body': 'Notification body',
          'payload': 'payload',
        });

        await service.scheduleReminder(rule);

        final channelId = ReminderNotificationService.getChannelId(
          deliveryMode: rule.deliveryMode,
          targetType: rule.targetType,
          targetId: rule.targetId,
          scheduleType: rule.scheduleType,
          categoryId: rule.categoryId,
        );

        expect(channelId, ReminderNotificationService.channelGentleV6);
        final wakeCalls = nativeAlarmCalls
            .where((call) => call.method == 'scheduleStandardWake')
            .toList(growable: false);
        expect(
          wakeCalls,
          hasLength(fixedStandardWakeScheduleWindowOccurrences),
        );
        final notificationIds = wakeCalls
            .map((call) => call.arguments['notificationId'] as int)
            .toSet();
        final occurrenceIds = wakeCalls
            .map((call) => call.arguments['occurrenceId'] as String)
            .toSet();
        final triggerMillis = wakeCalls
            .map((call) => call.arguments['scheduledTriggerMillis'] as int)
            .toSet();
        final requestCodes = wakeCalls
            .map((call) => call.arguments['nativeWakeRequestCode'] as int)
            .toSet();
        expect(notificationIds, hasLength(wakeCalls.length));
        expect(occurrenceIds, hasLength(wakeCalls.length));
        expect(triggerMillis, hasLength(wakeCalls.length));
        expect(requestCodes, hasLength(wakeCalls.length));

        final wakeCall = wakeCalls.first;
        final expectedFallbackNotificationId =
            service.getNotificationIdFor(rule.id) + DateTime.tuesday;
        expect(
          wakeCall.arguments['fallbackNotificationId'],
          expectedFallbackNotificationId,
        );
        expect(wakeCall.arguments['title'], 'Test Gentle');
        expect(
          wakeCall.arguments['deliveryMode'],
          DeliveryMode.gentleBeep.value,
        );
        expect(
          wakeCall.arguments['channelId'],
          ReminderNotificationService.channelGentleV6,
        );
        expect(
          wakeCall.arguments['targetType'],
          ReminderTargetType.custom.value,
        );
        expect(wakeCall.arguments['targetId'], 'custom_gentle_test');
        expect(
          wakeCall.arguments['scheduleType'],
          ReminderScheduleType.fixedTime.value,
        );
        expect(wakeCall.arguments['occurrenceId'], isNotEmpty);
        expect(wakeCall.arguments['scheduledTriggerMillis'], isA<int>());
        expect(wakeCall.arguments['nativeWakeRequestCode'], isA<int>());
        expect(
          wakeCall.arguments['nativeWakeRequestCode'],
          ReminderNotificationService.standardWakeRequestCode(
            ruleId: rule.id,
            notificationId: wakeCall.arguments['notificationId'] as int,
            scheduledTriggerMillis:
                wakeCall.arguments['scheduledTriggerMillis'] as int,
          ),
        );

        final isVerified = await service.verifyFixedTimeReminderScheduled(rule);
        expect(isVerified, isTrue);
      },
    );

    test('custom fixed-time strong schedules native alarm', () async {
      final service = container.read(reminderNotificationServiceProvider);

      final rule = await repository.saveFixedTimeReminder(
        targetType: ReminderTargetType.custom,
        targetId: 'custom_strong_test',
        title: 'Test Strong',
        hour: 15,
        minute: 0,
        daysOfWeek: const [], // Single
        deliveryMode: DeliveryMode.strongAlarm,
      );

      final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
      final hour = rule.hour ?? 0;
      final minute = rule.minute ?? 0;
      final occurrences = <DateTime>[];
      var checkDate = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
        hour,
        minute,
      );
      while (occurrences.length < 7) {
        if (checkDate.isAfter(DateTime.now())) {
          if (days.isEmpty || days.contains(checkDate.weekday)) {
            occurrences.add(checkDate);
          }
        }
        checkDate = checkDate.add(const Duration(days: 1));
      }

      for (final date in occurrences) {
        mockNativeAlarms.add({
          'ruleId': '${rule.id}_${service.debugReminderDateStr(date)}',
          'pendingIntentExists': true,
        });
      }

      await service.scheduleReminder(rule);

      final strongAlarmCalls = nativeAlarmCalls
          .where((call) => call.method == 'scheduleStrongAlarm')
          .toList();
      expect(strongAlarmCalls, isNotEmpty);

      final isVerified = await service.verifyFixedTimeReminderScheduled(rule);
      expect(isVerified, isTrue);
    });

    test(
      'scheduleStandardWake false keeps silent local notification scheduled',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
              MethodCall call,
            ) async {
              if (call.method == 'scheduleStandardWake') return false;
              return null;
            });

        final rule = await repository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'custom_silent_fail',
          title: 'Test Silent Fail',
          hour: 10,
          minute: 0,
          daysOfWeek: const [1],
          deliveryMode: DeliveryMode.silentNotification,
        );

        await service.scheduleReminder(rule);

        expect(
          localNotificationCalls.where(
            (call) => call.method == 'zonedSchedule',
          ),
          isNotEmpty,
        );
      },
    );

    test(
      'scheduleStandardWake false keeps gentle local notification scheduled',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
              MethodCall call,
            ) async {
              if (call.method == 'scheduleStandardWake') return false;
              return null;
            });

        final rule = await repository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'custom_gentle_fail',
          title: 'Test Gentle Fail',
          hour: 12,
          minute: 30,
          daysOfWeek: const [2],
          deliveryMode: DeliveryMode.gentleBeep,
        );

        await service.scheduleReminder(rule);

        expect(
          localNotificationCalls.where(
            (call) => call.method == 'zonedSchedule',
          ),
          isNotEmpty,
        );
      },
    );

    test(
      'silent reliability test reports wake warning after local scheduling',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
              MethodCall call,
            ) async {
              if (call.method == 'scheduleStandardWake') return false;
              return null;
            });

        final result = await service.showSilentTest(
          title: 'Silent Test',
          body: 'Body',
        );

        expect(result.primaryDeliveryOk, isTrue);
        expect(result.hasLockScreenWakeWarning, isTrue);
        expect(result.hasExactAlarmDelayWarning, isFalse);
        expect(
          localNotificationCalls.where(
            (call) => call.method == 'zonedSchedule',
          ),
          isNotEmpty,
        );
      },
    );

    test(
      'gentle reliability test falls back to inexact local scheduling',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
              MethodCall call,
            ) async {
              if (call.method == 'canScheduleExactAlarms') return false;
              if (call.method == 'scheduleStandardWake') return false;
              return null;
            });

        final result = await service.showGentleTest(
          title: 'Gentle Test',
          body: 'Body',
        );
        final scheduleCall = localNotificationCalls.lastWhere(
          (call) => call.method == 'zonedSchedule',
        );

        expect(result.primaryDeliveryOk, isTrue);
        expect(result.hasLockScreenWakeWarning, isTrue);
        expect(result.hasExactAlarmDelayWarning, isTrue);
        expect(
          scheduleCall.arguments['platformSpecifics']['scheduleMode'],
          AndroidScheduleMode.inexactAllowWhileIdle.name,
        );
      },
    );

    test(
      'silent and gentle reliability tests use fresh notification and wake request codes',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        await service.showSilentTest(title: 'Silent One', body: 'Body');
        await Future<void>.delayed(const Duration(milliseconds: 1));
        await service.showGentleTest(title: 'Gentle One', body: 'Body');
        await Future<void>.delayed(const Duration(milliseconds: 1));
        await service.showSilentTest(title: 'Silent Two', body: 'Body');

        final wakeCalls = nativeAlarmCalls
            .where((call) => call.method == 'scheduleStandardWake')
            .toList();
        final notificationIds = wakeCalls
            .map((call) => call.arguments['notificationId'] as int)
            .toList();
        final requestCodes = wakeCalls
            .map((call) => call.arguments['nativeWakeRequestCode'] as int)
            .toList();

        expect(wakeCalls, hasLength(3));
        expect(notificationIds.toSet(), hasLength(3));
        expect(requestCodes.toSet(), hasLength(3));
        for (final call in wakeCalls) {
          expect(
            call.arguments['nativeWakeRequestCode'],
            ReminderNotificationService.standardWakeRequestCode(
              ruleId: call.arguments['ruleId'] as String,
              notificationId: call.arguments['notificationId'] as int,
              scheduledTriggerMillis:
                  call.arguments['scheduledTriggerMillis'] as int,
            ),
          );
        }
      },
    );

    test(
      'saving an existing custom reminder cancels previous scheduled instances',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        final rule = await repository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'custom_cancel_test',
          title: 'Test Cancel Old',
          hour: 18,
          minute: 0,
          daysOfWeek: const [],
          deliveryMode: DeliveryMode.gentleBeep,
        );

        await service.scheduleReminder(rule);

        // Save again on same target (updates rule, schedules new, cancels old)
        final ruleUpdated = await repository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'custom_cancel_test',
          title: 'Test Cancel New',
          hour: 19,
          minute: 0,
          daysOfWeek: const [],
          deliveryMode: DeliveryMode.gentleBeep,
        );

        await service.cancelReminder(rule);
        await service.scheduleReminder(ruleUpdated);

        final cancelCalls = localNotificationCalls
            .where((call) => call.method == 'cancel')
            .toList();
        expect(cancelCalls, isNotEmpty);
      },
    );

    test(
      'disabled/deleted custom reminder cancels pending notifications/native alarms',
      () async {
        final service = container.read(reminderNotificationServiceProvider);

        final rule = await repository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'custom_disable_test',
          title: 'Test Disable',
          hour: 8,
          minute: 0,
          daysOfWeek: const [],
          deliveryMode: DeliveryMode.gentleBeep,
        );

        await service.scheduleReminder(rule);
        await service.cancelReminder(rule);

        final cancelWakeCalls = nativeAlarmCalls
            .where((call) => call.method == 'cancelStandardWake')
            .toList();
        expect(cancelWakeCalls, isNotEmpty);
      },
    );
  });
}
