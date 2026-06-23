import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull, isTrue, isFalse;
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/notifications/prayer_notification_scheduler.dart';

void main() {
  ReminderRule createDummyRule({String id = 'test_rule'}) {
    return ReminderRule(
      id: id,
      remoteId: '',
      targetType: 'custom',
      targetId: 'none',
      title: 'Title',
      isCore: false,
      canDisable: true,
      deliveryMode: 'strong_alarm',
      snoozePolicy: 'enabled',
      vibrationEnabled: true,
      scheduleType: 'fixed',
      tone: 'default',
      isEnabled: true,
      syncStatus: 'synced',
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      version: 1,
    );
  }

  group('Step 2 - Flutter metadata tests', () {
    late ReminderNotificationService service;
    late List<MethodCall> channelLog;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      channelLog = [];
      const MethodChannel('iam/native_alarm')
          .setMockMethodCallHandler((MethodCall methodCall) async {
        channelLog.add(methodCall);
        return null;
      });
      service = ReminderNotificationService();
      ReminderNotificationService.activeNativeAlarmIdNotifier.value = null;
      ReminderNotificationService.activeAlarmRuleIdNotifier.value = null;
      ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = null;
    });

    test('1. Active full-payload query restores exact occurrence ID', () async {
      const MethodChannel('iam/native_alarm').setMockMethodCallHandler((call) async {
        if (call.method == 'getActiveStrongAlarmPayload') {
          return {
            'ruleId': 'r1',
            'occurrenceId': 'occ_exact',
            'triggerAtMillis': 1000,
          };
        }
        return null;
      });
      await service.checkActiveNativeAlarm();
      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'occ_exact');
      expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, 'r1');
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNotNull);
    });

    test('2. No active alarm clears all three notifiers', () async {
      ReminderNotificationService.activeNativeAlarmIdNotifier.value = 'stale';
      ReminderNotificationService.activeAlarmRuleIdNotifier.value = 'stale';
      ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = NativeStrongAlarmTrigger.tryParse({'ruleId': 'stale', 'occurrenceId': 'stale'});

      const MethodChannel('iam/native_alarm').setMockMethodCallHandler((call) async {
        if (call.method == 'getActiveStrongAlarmPayload') {
          return null;
        }
        return null;
      });
      await service.checkActiveNativeAlarm();
      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, isNull);
      expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, isNull);
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
    });

    test('3. Native query failure clears all three notifiers', () async {
      ReminderNotificationService.activeNativeAlarmIdNotifier.value = 'stale';
      ReminderNotificationService.activeAlarmRuleIdNotifier.value = 'stale';
      ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = NativeStrongAlarmTrigger.tryParse({'ruleId': 'stale', 'occurrenceId': 'stale'});

      const MethodChannel('iam/native_alarm').setMockMethodCallHandler((call) async {
        if (call.method == 'getActiveStrongAlarmPayload') {
          throw PlatformException(code: 'ERR');
        }
        return null;
      });
      await service.checkActiveNativeAlarm();
      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, isNull);
      expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, isNull);
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
    });

    test('4. Wrong-type callback map does not throw', () {
      expect(() => NativeStrongAlarmTrigger.tryParse({'ruleId': 123, 'triggerAtMillis': 'abc'}), returnsNormally);
      expect(NativeStrongAlarmTrigger.tryParse({'ruleId': 123, 'triggerAtMillis': 'abc'}), isNull);
    });

    test('5. Blank fallback ID is not stored', () {
      ReminderNotificationService.handleNativeAlarmMethodCall(
        const MethodCall('alarmTriggered', {'isStrongAlarm': true, 'alarmId': '   ', 'ruleId': '  '})
      );
      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, isNull);
      expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, isNull);
    });

    test('6. Actual schedule builder rejects blank occurrence ID', () {
      expect(() => ReminderNotificationService.buildStrongAlarmScheduleArguments(
        rule: createDummyRule(),
        occurrenceId: '   ',
        title: '',
        body: '',
        triggerAtMillis: 1000,
        payload: '',
        dismissLabel: '',
        snoozeLabel: ''
      ), throwsA(isA<ArgumentError>()));
    });

    test('7. Actual schedule builder rejects invalid trigger time', () {
      expect(() => ReminderNotificationService.buildStrongAlarmScheduleArguments(
        rule: createDummyRule(),
        occurrenceId: 'occ',
        title: '',
        body: '',
        triggerAtMillis: -10,
        payload: '',
        dismissLabel: '',
        snoozeLabel: ''
      ), throwsA(isA<ArgumentError>()));
    });

    test('8. Actual prayer helper keeps canonical identity', () {
      final rule = createDummyRule();
      final date = DateTime(2026, 1, 1);
      final args = buildPrayerStrongAlarmArguments(
        rule: rule,
        date: date,
        notifyTime: date,
        titleText: 'title',
        bodyText: 'body',
        dismissLabel: 'dim',
        snoozeLabel: 'snooze',
      );
      
      final payload = args['payload'] as String;
      final decoded = ReminderOccurrenceMetadata.tryDecodePayload(payload);
      expect(args['occurrenceId'], decoded!.occurrenceId);
      expect(decoded.occurrenceId, decoded.nativeAlarmId);
      expect(args['occurrenceId'], '${rule.id}_2026-01-01');
    });

    group('9. handleNativeAlarmMethodCall tests', () {
      setUp(() {
        ReminderNotificationService.activeNativeAlarmIdNotifier.value = 'stale_id';
        ReminderNotificationService.activeAlarmRuleIdNotifier.value = 'stale_rule';
        ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = 
            NativeStrongAlarmTrigger(
              ruleId: 'stale_rule', 
              occurrenceId: 'stale_occ', 
              triggerAtMillis: 0, 
              snoozeAllowed: true, 
              maxSnoozeCount: 2,
              missionRequired: false,
              missionInactivityTimeoutSeconds: 30,
              payload: null,
            );
      });

      test('9.1 Wrong-type alarmId with valid String ruleId does not throw', () async {
        await ReminderNotificationService.handleNativeAlarmMethodCall(
          const MethodCall('alarmTriggered', {
            'isStrongAlarm': true,
            'alarmId': 123,
            'ruleId': 'valid_rule'
          })
        );
        expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'valid_rule');
        expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, 'valid_rule');
        expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
      });

      test('9.2 Wrong-type alarmId and wrong-type ruleId do not throw and clear all notifiers', () async {
        await ReminderNotificationService.handleNativeAlarmMethodCall(
          const MethodCall('alarmTriggered', {
            'isStrongAlarm': true,
            'alarmId': 123,
            'ruleId': 456
          })
        );
        expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, isNull);
        expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, isNull);
        expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
      });

      test('9.3 Blank occurrenceId with valid alarmId uses alarmId', () async {
        await ReminderNotificationService.handleNativeAlarmMethodCall(
          const MethodCall('alarmTriggered', {
            'isStrongAlarm': true,
            'occurrenceId': '  ',
            'alarmId': 'valid_alarm',
            'ruleId': 'valid_rule'
          })
        );
        expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'valid_alarm');
        expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value?.occurrenceId, 'valid_alarm');
      });

      test('9.4 Blank occurrenceId and blank alarmId are rejected', () async {
        await ReminderNotificationService.handleNativeAlarmMethodCall(
          const MethodCall('alarmTriggered', {
            'isStrongAlarm': true,
            'occurrenceId': '  ',
            'alarmId': '  ',
            'ruleId': 'valid_rule'
          })
        );
        // It falls back to legacy handler, which uses ruleId
        expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'valid_rule');
        expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
      });

      test('9.5 Stored ruleId and occurrenceId are trimmed', () async {
        await ReminderNotificationService.handleNativeAlarmMethodCall(
          const MethodCall('alarmTriggered', {
            'isStrongAlarm': true,
            'occurrenceId': ' occ_spaced ',
            'ruleId': ' rule_spaced '
          })
        );
        expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'occ_spaced');
        expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, 'rule_spaced');
        expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value?.occurrenceId, 'occ_spaced');
        expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value?.ruleId, 'rule_spaced');
      });

      test('9.6 Legacy fallback clears stale typed trigger state', () async {
        await ReminderNotificationService.handleNativeAlarmMethodCall(
          const MethodCall('alarmTriggered', {
            'isStrongAlarm': true,
            'alarmId': 'legacy_alarm',
            'ruleId': 'legacy_rule' // missing triggerAtMillis etc causes tryParse to fail? No, tryParse has defaults. Let's send invalid ruleId type?
            // Actually tryParse only fails if ruleId/occurrenceId are missing/invalid.
          })
        );
        // Since triggerAtMillis defaults to 0, tryParse WILL succeed for this!
        // To make tryParse fail and trigger legacy fallback, we can omit ruleId entirely.
        await ReminderNotificationService.handleNativeAlarmMethodCall(
          const MethodCall('alarmTriggered', {
            'isStrongAlarm': true,
            'alarmId': 'legacy_alarm',
          })
        );
        expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'legacy_alarm');
        expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, 'legacy_alarm');
        expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
      });
    });
  });
}
