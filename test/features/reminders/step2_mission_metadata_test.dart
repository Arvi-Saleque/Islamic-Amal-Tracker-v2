import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull, isTrue, isFalse;
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';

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
    setUp(() {
      ReminderNotificationService.activeNativeAlarmIdNotifier.value = null;
      ReminderNotificationService.activeAlarmRuleIdNotifier.value = null;
      ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = null;
    });

    test('1. Full ReminderOccurrenceMetadata mission round-trip', () {
      final rule = createDummyRule().copyWith(
        missionType: const Value('dhikr'),
        missionTarget: const Value(10),
        missionDhikrText: const Value('Subhanallah'),
      );

      final original = ReminderOccurrenceMetadata.forRule(
        rule: rule,
        triggerAt: DateTime(2026, 1, 1),
      );

      final decoded = ReminderOccurrenceMetadata.tryDecodePayload(original.encodePayload());
      expect(decoded, isNotNull);
      expect(decoded!.ruleId, 'test_rule');
      expect(decoded.missionRequired, isTrue);
      expect(decoded.missionType, 'dhikr');
      expect(decoded.missionTarget, 10);
      expect(decoded.missionDhikrText, 'Subhanallah');
      expect(decoded.snoozeAllowed, isTrue);
      expect(decoded.maxSnoozeCount, 2);
    });

    test('2. Legacy metadata defaults', () {
      final legacyJson = {
        'kind': 'reminder',
        'ruleId': 'old_rule',
        'occurrenceId': 'old_occ',
        'scheduledTriggerMillis': 0,
        'deliveryMode': 'gentle',
        'scheduleType': 'fixed',
        'targetType': 'custom',
        'targetId': 'none'
      };
      final decoded = ReminderOccurrenceMetadata.tryDecodePayload(jsonEncode(legacyJson));
      expect(decoded, isNotNull);
      expect(decoded!.missionRequired, isFalse);
      expect(decoded.missionType, isNull);
      expect(decoded.missionInactivityTimeoutSeconds, 30);
      expect(decoded.snoozeAllowed, isTrue);
      expect(decoded.maxSnoozeCount, 2);
    });

    test('3. Canonical occurrence ID override is encoded unchanged', () {
      final meta = ReminderOccurrenceMetadata.forRule(
        rule: createDummyRule(),
        triggerAt: DateTime(2026),
        occurrenceId: 'canonical_123',
      );
      expect(meta.occurrenceId, 'canonical_123');
      final decoded = ReminderOccurrenceMetadata.tryDecodePayload(meta.encodePayload());
      expect(decoded!.occurrenceId, 'canonical_123');
    });

    test('4. Fixed-alarm actual argument builder identity equality', () {
      final rule = createDummyRule();
      final date = DateTime(2026);
      final payloadStr = ReminderNotificationService.payloadFor(
        rule,
        triggerAt: date,
        nativeAlarmId: 'channel_id',
        occurrenceId: 'channel_id',
      );
      final args = ReminderNotificationService.buildStrongAlarmScheduleArguments(
        rule: rule,
        occurrenceId: 'channel_id',
        title: '',
        body: '',
        triggerAtMillis: date.millisecondsSinceEpoch,
        payload: payloadStr,
        dismissLabel: '',
        snoozeLabel: '',
      );
      
      final decoded = ReminderOccurrenceMetadata.tryDecodePayload(args['payload'] as String);
      expect(args['occurrenceId'], 'channel_id');
      expect(decoded!.occurrenceId, 'channel_id');
      expect(decoded.nativeAlarmId, 'channel_id');
    });

    test('5. Prayer actual argument builder identity equality', () {
      final rule = createDummyRule(id: 'prayer_rule').copyWith(targetType: 'prayer');
      final date = DateTime(2026);
      final args = ReminderNotificationService.buildStrongAlarmScheduleArguments(
        rule: rule,
        occurrenceId: '${rule.id}_2026-01-01',
        title: '',
        body: '',
        triggerAtMillis: date.millisecondsSinceEpoch,
        payload: ReminderNotificationService.payloadFor(
          rule,
          triggerAt: date,
          nativeAlarmId: '${rule.id}_2026-01-01',
          occurrenceId: '${rule.id}_2026-01-01',
        ),
        dismissLabel: '',
        snoozeLabel: '',
      );
      final decoded = ReminderOccurrenceMetadata.tryDecodePayload(args['payload'] as String);
      expect(args['occurrenceId'], '${rule.id}_2026-01-01');
      expect(decoded!.occurrenceId, '${rule.id}_2026-01-01');
    });

    test('6. Mission schedule argument map contains every required field', () {
      final rule = createDummyRule().copyWith(
        missionType: const Value('dhikr'),
        missionTarget: const Value(5),
      );
      final args = ReminderNotificationService.buildStrongAlarmScheduleArguments(
        rule: rule,
        occurrenceId: 'o1',
        title: 't1',
        body: 'b1',
        triggerAtMillis: 100,
        payload: 'p1',
        dismissLabel: 'd1',
        snoozeLabel: 's1',
      );
      expect(args['ruleId'], 'test_rule');
      expect(args['occurrenceId'], 'o1');
      expect(args['title'], 't1');
      expect(args['body'], 'b1');
      expect(args['triggerAtMillis'], 100);
      expect(args['payload'], 'p1');
      expect(args['dismissLabel'], 'd1');
      expect(args['snoozeLabel'], 's1');
      expect(args['tone'], 'default');
      expect(args['missionRequired'], true);
      expect(args['missionType'], 'dhikr');
      expect(args['missionTarget'], 5);
      expect(args['missionInactivityTimeoutSeconds'], 30);
      expect(args['snoozeAllowed'], true);
      expect(args['maxSnoozeCount'], 2);
    });

    test('7. Non-mission argument map sends missionRequired=false', () {
      final args = ReminderNotificationService.buildStrongAlarmScheduleArguments(
        rule: createDummyRule(),
        occurrenceId: 'o1',
        title: 't',
        body: 'b',
        triggerAtMillis: 0,
        payload: 'p',
        dismissLabel: 'd',
        snoozeLabel: 's',
      );
      expect(args['missionRequired'], false);
    });

    test('8. Blank canonical occurrence is rejected before channel invocation', () {
      final trigger = NativeStrongAlarmTrigger.tryParse({
        'ruleId': 'valid',
        'occurrenceId': '   ',
      });
      expect(trigger, isNull);
    });

    test('9. Native trigger parser parses every field', () {
      final trigger = NativeStrongAlarmTrigger.tryParse({
        'ruleId': 'r1',
        'occurrenceId': 'o1',
        'triggerAtMillis': 1000,
        'payload': '{"kind":"reminder"}',
        'title': 'tit',
        'body': 'bod',
        'tone': 'beep',
        'snoozeMinutes': 5,
        'missionRequired': true,
        'missionType': 'dhikr',
        'missionTarget': 5,
        'missionDhikrText': 'Subhanallah',
        'missionInactivityTimeoutSeconds': 45,
        'maxSnoozeCount': 3,
        'snoozeAllowed': false,
      });
      expect(trigger, isNotNull);
      expect(trigger!.ruleId, 'r1');
      expect(trigger.occurrenceId, 'o1');
      expect(trigger.triggerAtMillis, 1000);
      expect(trigger.payload, '{"kind":"reminder"}');
      expect(trigger.title, 'tit');
      expect(trigger.body, 'bod');
      expect(trigger.tone, 'beep');
      expect(trigger.snoozeMinutes, 5);
      expect(trigger.missionRequired, true);
      expect(trigger.missionType, 'dhikr');
      expect(trigger.missionTarget, 5);
      expect(trigger.missionDhikrText, 'Subhanallah');
      expect(trigger.missionInactivityTimeoutSeconds, 45);
      expect(trigger.maxSnoozeCount, 3);
      expect(trigger.snoozeAllowed, isFalse);
    });

    test('10. Full alarmTriggered handling stores occurrence and rule IDs separately', () async {
      await ReminderNotificationService.handleNativeAlarmMethodCall(
        const MethodCall('alarmTriggered', {
          'ruleId': 'real_rule',
          'occurrenceId': 'real_occ',
          'isStrongAlarm': true,
          'missionRequired': true,
        }),
      );
      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'real_occ');
      expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, 'real_rule');
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNotNull);
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value!.ruleId, 'real_rule');
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value!.occurrenceId, 'real_occ');
    });

    test('11. Legacy String handling clears stale typed trigger state', () async {
      ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = const NativeStrongAlarmTrigger(
        ruleId: 'stale', occurrenceId: 'stale', triggerAtMillis: 0, payload: ''
      );
      await ReminderNotificationService.handleNativeAlarmMethodCall(
        const MethodCall('alarmTriggered', 'legacy_id'),
      );
      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'legacy_id');
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
    });

    test('12. Legacy incomplete map handling does not crash and clears stale typed trigger state', () async {
      ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = const NativeStrongAlarmTrigger(
        ruleId: 'stale', occurrenceId: 'stale', triggerAtMillis: 0, payload: ''
      );
      await ReminderNotificationService.handleNativeAlarmMethodCall(
        const MethodCall('alarmTriggered', {
          'alarmId': 'legacy_id',
          'isStrongAlarm': true,
        }),
      );
      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'legacy_id');
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
    });

    test('13. Blank native callback identity is rejected', () async {
      await ReminderNotificationService.handleNativeAlarmMethodCall(
        const MethodCall('alarmTriggered', {
          'ruleId': ' ',
          'occurrenceId': ' ',
          'isStrongAlarm': true,
        }),
      );
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNull);
    });

    test('14. Snoozed occurrence identity remains canonical', () {
      final trigger = NativeStrongAlarmTrigger.tryParse({
        'ruleId': 'r1',
        'occurrenceId': 'o1_snooze',
      });
      expect(trigger!.occurrenceId, 'o1_snooze');
    });
  });
}
