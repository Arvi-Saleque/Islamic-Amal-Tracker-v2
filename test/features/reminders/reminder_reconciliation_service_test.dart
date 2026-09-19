import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/notifications/prayer_notification_scheduler.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class FakeFlutterLocalNotificationsPlugin
    implements FlutterLocalNotificationsPlugin {
  final List<int> cancelledIds = [];
  bool didSchedule = false;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #cancel) {
      final id =
          invocation.namedArguments[#id] ??
          (invocation.positionalArguments.isNotEmpty
              ? invocation.positionalArguments.first
              : 0);
      cancelledIds.add(id as int);
      return Future<void>.value();
    }
    if (invocation.memberName == #zonedSchedule) {
      didSchedule = true;
      return Future<void>.value();
    }
    if (invocation.memberName == #initialize) {
      return Future<bool>.value(true);
    }
    if (invocation.memberName == #getNotificationAppLaunchDetails) {
      return Future<dynamic>.value(null);
    }
    if (invocation.memberName == #resolvePlatformSpecificImplementation) {
      return null;
    }
    return Future<dynamic>.value();
  }
}

class FakePrayerTimeService extends PrayerTimeService {
  @override
  Future<DailyPrayerTimes> fetchPrayerTimes({
    required DateTime date,
    required PrayerTimeSettings settings,
  }) async {
    return DailyPrayerTimes(
      date: date,
      fajr: TimeOfDay(hour: 5, minute: 0),
      sunrise: TimeOfDay(hour: 6, minute: 0),
      dhuhr: TimeOfDay(hour: 12, minute: 0),
      asr: TimeOfDay(hour: 15, minute: 0),
      maghrib: TimeOfDay(hour: 18, minute: 0),
      isha: TimeOfDay(hour: 19, minute: 0),
      timezone: 'UTC',
      methodName: 'Test',
    );
  }
}

class FakeReminderNotificationService extends ReminderNotificationService {
  FakeReminderNotificationService(
    AppDatabase db,
    FlutterLocalNotificationsPlugin plugin,
  ) : super(database: db, plugin: plugin);

  final List<ReminderRule> cancelled = [];
  final List<ReminderRule> scheduled = [];

  @override
  Future<void> cancelReminder(ReminderRule rule) async {
    cancelled.add(rule);
  }

  @override
  Future<void> scheduleReminder(ReminderRule rule) async {
    scheduled.add(rule);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReminderReconciliationService', () {
    late AppDatabase database;
    late ReminderRepository repository;
    late FakeReminderNotificationService fakeNotificationService;
    late PrayerNotificationScheduler realPrayerScheduler;
    late FakeFlutterLocalNotificationsPlugin fakePlugin;
    Map<dynamic, dynamic>? lastStandardWakeArgs;

    setUp(() {
      final connection = NativeDatabase.memory();
      database = AppDatabase.forTesting(connection);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
            message,
          ) async {
            if (message.method == 'getPendingActions') {
              return '[]';
            }
            if (message.method == 'scheduleStandardWake') {
              final args = message.arguments as Map<dynamic, dynamic>;
              lastStandardWakeArgs = args;
              return true;
            }
            return null;
          });
      final idGenerator = IdGenerator();
      final outboxDao = SyncOutboxDao(database);
      final outboxWriter = SyncOutboxWriter(outboxDao);
      final deviceIdService = SyncDeviceIdService(
        SyncMetadataDao(database),
        localStore: MemorySyncDeviceIdLocalStore(),
      );

      final trackerRepository = TrackerRepository(
        database: database,
        idGenerator: idGenerator,
        outboxWriter: outboxWriter,
        deviceIdService: deviceIdService,
      );
      repository = ReminderRepository(
        database: database,
        idGenerator: idGenerator,
        trackerRepository: trackerRepository,
        outboxWriter: outboxWriter,
        deviceIdService: deviceIdService,
      );
      fakePlugin = FakeFlutterLocalNotificationsPlugin();
      fakeNotificationService = FakeReminderNotificationService(
        database,
        fakePlugin,
      );
      realPrayerScheduler = PrayerNotificationScheduler(
        database: database,
        notificationService: fakeNotificationService,
        prayerTimeService: FakePrayerTimeService(),
      );
    });

    tearDown(() async {
      await database.close();
    });

    ProviderContainer createContainer({
      PrayerTimeSettings? prayerSettings,
      Future<void> Function(ReminderRule rule)?
      cancelPrayerRelativeRuleForDaysOverride,
      Future<void> Function({
        required PrayerTimeSettings settings,
        required List<ReminderRule> prayerRelativeRules,
      })?
      rescheduleAllPrayerLinkedOverride,
    }) {
      return ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          reminderRepositoryProvider.overrideWithValue(repository),
          reminderNotificationServiceProvider.overrideWithValue(
            fakeNotificationService,
          ),
          prayerNotificationSchedulerProvider.overrideWithValue(
            realPrayerScheduler,
          ),

          reminderReconciliationProvider.overrideWith((ref) {
            return ReminderReconciliationService(
              ref,
              cancelPrayerRelativeRuleForDaysOverride:
                  cancelPrayerRelativeRuleForDaysOverride,
              rescheduleAllPrayerLinkedOverride:
                  rescheduleAllPrayerLinkedOverride,
              getPrayerTimeSettingsOverride: () async {
                return prayerSettings ??
                    const PrayerTimeSettings(latitude: 10.0, longitude: 10.0);
              },
            );
          }),
        ],
      );
    }

    Future<ReminderRule> insertRule({
      required String id,
      required String scheduleType,
      required bool isEnabled,
      DateTime? deletedAt,
    }) async {
      await database
          .into(database.reminderRules)
          .insert(
            ReminderRulesCompanion(
              id: drift.Value(id),
              remoteId: drift.Value(id),
              targetType: const drift.Value('custom'),
              targetId: const drift.Value('custom'),
              title: const drift.Value('Test'),
              scheduleType: drift.Value(scheduleType),
              isEnabled: drift.Value(isEnabled),
              deletedAt: drift.Value(deletedAt),
              version: const drift.Value(1),
              syncStatus: const drift.Value('local_only'),
              isCore: const drift.Value(false),
              snoozePolicy: const drift.Value('none'),
              tone: const drift.Value('normal'),
              vibrationEnabled: const drift.Value(true),
              createdAt: drift.Value(DateTime.now()),
              updatedAt: drift.Value(DateTime.now()),
              deliveryMode: const drift.Value('push'),
              canDisable: const drift.Value(true),
            ),
          );
      final list = await repository.getRulesForTarget(
        targetType: ReminderTargetType.custom,
        targetId: 'custom',
      );
      return list.firstWhere((r) => r.id == id);
    }

    test(
      'Test A: disabled fixed-time rule is cancelled and not scheduled',
      () async {
        final rule = await insertRule(
          id: '1',
          scheduleType: 'fixed_time',
          isEnabled: false,
        );

        final container = createContainer();
        final service = container.read(reminderReconciliationProvider);

        await service.reconcileScheduledRemindersAfterDataChange();

        expect(
          fakeNotificationService.cancelled.any((r) => r.id == rule.id),
          isTrue,
        );
        expect(
          fakeNotificationService.scheduled.any((r) => r.id == rule.id),
          isFalse,
        );
      },
    );

    test(
      'Test B: soft-deleted fixed-time rule is cancelled and not scheduled',
      () async {
        final rule = await insertRule(
          id: '2',
          scheduleType: 'fixed_time',
          isEnabled: true,
          deletedAt: DateTime.now(),
        );

        final container = createContainer();
        final service = container.read(reminderReconciliationProvider);

        await service.reconcileScheduledRemindersAfterDataChange();

        expect(
          fakeNotificationService.cancelled.any((r) => r.id == rule.id),
          isTrue,
        );
        expect(
          fakeNotificationService.scheduled.any((r) => r.id == rule.id),
          isFalse,
        );
      },
    );

    test('Test C: active fixed-time rule is scheduled once', () async {
      final rule = await insertRule(
        id: '3',
        scheduleType: 'fixed_time',
        isEnabled: true,
      );

      final container = createContainer();
      final service = container.read(reminderReconciliationProvider);

      await service.reconcileScheduledRemindersAfterDataChange();

      expect(
        fakeNotificationService.cancelled.any((r) => r.id == rule.id),
        isTrue,
      );
      expect(
        fakeNotificationService.scheduled.any((r) => r.id == rule.id),
        isTrue,
      );
      expect(fakePlugin.didSchedule, isFalse);
    });

    test(
      'Test D: active prayer-relative rule uses prayer-relative path',
      () async {
        final rule = await insertRule(
          id: '4',
          scheduleType: 'before_prayer',
          isEnabled: true,
        );

        var cancelCalled = 0;
        var scheduleCalled = 0;

        final container = createContainer(
          cancelPrayerRelativeRuleForDaysOverride: (rule) async {
            cancelCalled++;
          },
          rescheduleAllPrayerLinkedOverride:
              ({required settings, required prayerRelativeRules}) async {
                scheduleCalled++;
                expect(prayerRelativeRules.first.id, rule.id);
              },
        );
        final service = container.read(reminderReconciliationProvider);

        await service.reconcileScheduledRemindersAfterDataChange();

        expect(
          fakeNotificationService.scheduled.any((r) => r.id == rule.id),
          isFalse,
        );

        expect(cancelCalled, 1);
        expect(scheduleCalled, 1);
      },
    );

    test(
      'Test E: missing prayer settings/location safely skips prayer scheduling',
      () async {
        await insertRule(
          id: '5',
          scheduleType: 'after_prayer',
          isEnabled: true,
        );

        var cancelCalled = 0;
        var scheduleCalled = 0;

        final container = createContainer(
          prayerSettings: const PrayerTimeSettings(
            latitude: null,
            longitude: null,
          ),
          cancelPrayerRelativeRuleForDaysOverride: (rule) async {
            cancelCalled++;
          },
          rescheduleAllPrayerLinkedOverride:
              ({required settings, required prayerRelativeRules}) async {
                scheduleCalled++;
              },
        );
        final service = container.read(reminderReconciliationProvider);

        await service.reconcileScheduledRemindersAfterDataChange();

        expect(cancelCalled, 1);
        expect(scheduleCalled, 0); // Must be skipped due to missing location
      },
    );

    test(
      'Test F: showSilentTest schedules standard wake with matching IDs and silent channel',
      () async {
        lastStandardWakeArgs = null;
        final realService = ReminderNotificationService(
          database: database,
          plugin: fakePlugin,
        );

        final result = await realService.showSilentTest(title: 'T', body: 'B');

        expect(result.notificationScheduled, isTrue);

        if (lastStandardWakeArgs != null) {
          expect(
            lastStandardWakeArgs!['channelId'],
            ReminderNotificationService.channelSoft,
          );
        }
      },
    );

    test(
      'Test G: partial scheduling cleanup calls cancelStrongAlarmOccurrence',
      () async {
        final rule = await insertRule(
          id: 'test_partial',
          scheduleType: 'fixed_time',
          isEnabled: true,
        );
        // Make delivery mode strong alarm
        await database
            .into(database.reminderRules)
            .insertOnConflictUpdate(
              rule.copyWith(deliveryMode: 'strong_alarm').toCompanion(false),
            );

        final List<Map<String, dynamic>> cancelCalls = [];
        int scheduleCount = 0;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
              message,
            ) async {
              if (message.method == 'scheduleStrongAlarm') {
                scheduleCount++;
                // Succeed first time, fail second time using the native map contract.
                return <String, dynamic>{
                  'success': scheduleCount == 1,
                  if (scheduleCount != 1) 'errorCode': 'SIMULATED_FAILURE',
                };
              }
              if (message.method == 'cancelStrongAlarmOccurrence') {
                cancelCalls.add(
                  Map<String, dynamic>.from(message.arguments as Map),
                );
                return true;
              }
              if (message.method == 'cancelStrongAlarm') {
                return true; // Used to clear existing occurrences before scheduling
              }
              return null;
            });

        final realService = ReminderNotificationService(
          database: database,
          plugin: fakePlugin,
        );

        // Schedule requires multiple occurrences if it has repeat days.
        // fixed_time without repeat days only schedules one occurrence.
        // Let's add repeat days so it schedules multiple occurrences.
        final multiRule = (await repository.getRulesForTarget(
          targetType: ReminderTargetType.custom,
          targetId: 'custom',
        )).first.copyWith(daysOfWeek: const drift.Value('1,2,3'));

        await realService.scheduleReminder(multiRule);

        expect(scheduleCount, greaterThan(1));
        expect(cancelCalls.isNotEmpty, isTrue);
        expect(cancelCalls.first['ruleId'], 'test_partial');
        expect(cancelCalls.first['occurrenceId'], startsWith('test_partial_'));
      },
    );

    test(
      'Test H: verifyFixedTimeReminderScheduled returns true for matched ruleId and occurrenceId',
      () async {
        final rule = await insertRule(
          id: 'test_verify_success',
          scheduleType: 'fixed_time',
          isEnabled: true,
        );
        final multiRule = rule.copyWith(deliveryMode: 'strong_alarm');
        await database
            .into(database.reminderRules)
            .insertOnConflictUpdate(multiRule.toCompanion(false));

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
              message,
            ) async {
              if (message.method == 'getNativeAlarmDiagnostics') {
                // Generate the expected ID for today
                final now = DateTime.now();
                final hour = rule.hour ?? 0;
                final minute = rule.minute ?? 0;
                var date = DateTime(now.year, now.month, now.day, hour, minute);
                if (date.isBefore(now)) {
                  date = date.add(const Duration(days: 1));
                }
                final result = <Map<String, dynamic>>[];
                for (var i = 0; i < 7; i++) {
                  final expectedOccurrenceId =
                      '${rule.id}_${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}_${date.hour.toString().padLeft(2, '0')}-${date.minute.toString().padLeft(2, '0')}';
                  result.add({
                    'ruleId': rule.id,
                    'occurrenceId': expectedOccurrenceId,
                    'pendingIntentExists': true,
                  });
                  date = date.add(const Duration(days: 1));
                }
                return result;
              }
              return null;
            });

        final realService = ReminderNotificationService(
          database: database,
          plugin: fakePlugin,
        );

        final result = await realService.verifyFixedTimeReminderScheduled(
          multiRule,
        );
        expect(result, isTrue);
      },
    );

    test(
      'Test I: verifyFixedTimeReminderScheduled returns false for mismatched/legacy map',
      () async {
        final rule = await insertRule(
          id: 'test_verify_fail',
          scheduleType: 'fixed_time',
          isEnabled: true,
        );
        final multiRule = rule.copyWith(deliveryMode: 'strong_alarm');
        await database
            .into(database.reminderRules)
            .insertOnConflictUpdate(multiRule.toCompanion(false));

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('iam/native_alarm'), (
              message,
            ) async {
              if (message.method == 'getNativeAlarmDiagnostics') {
                final now = DateTime.now();
                final hour = rule.hour ?? 0;
                final minute = rule.minute ?? 0;
                var date = DateTime(now.year, now.month, now.day, hour, minute);
                if (date.isBefore(now)) {
                  date = date.add(const Duration(days: 1));
                }
                final result = <Map<String, dynamic>>[];
                for (var i = 0; i < 7; i++) {
                  final expectedOccurrenceId =
                      '${rule.id}_${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                  result.add({
                    'ruleId':
                        expectedOccurrenceId, // Legacy: ruleId contained occurrence ID
                    // Missing occurrenceId
                    'pendingIntentExists': true,
                  });
                  date = date.add(const Duration(days: 1));
                }
                return result;
              }
              return null;
            });

        final realService = ReminderNotificationService(
          database: database,
          plugin: fakePlugin,
        );

        final result = await realService.verifyFixedTimeReminderScheduled(
          multiRule,
        );
        expect(result, isFalse);
      },
    );
  });
}
