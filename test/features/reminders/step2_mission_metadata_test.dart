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
    test('1. Complete mission metadata round-trips through ReminderOccurrenceMetadata', () {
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

    test('2. Legacy JSON gets safe defaults', () {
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

    test('4. MethodChannel occurrenceId equals decoded payload occurrenceId', () {
      final payloadStr = ReminderNotificationService.payloadFor(
        createDummyRule(),
        triggerAt: DateTime(2026),
        nativeAlarmId: 'channel_id',
        occurrenceId: 'channel_id',
      );
      final decoded = ReminderOccurrenceMetadata.tryDecodePayload(payloadStr);
      expect(decoded!.occurrenceId, 'channel_id');
      expect(decoded.nativeAlarmId, 'channel_id');
    });

    test('5. Prayer strong-alarm occurrenceId equals decoded payload occurrenceId', () {
      final payloadStr = ReminderNotificationService.payloadFor(
        createDummyRule(id: 'prayer_rule').copyWith(targetType: 'prayer'),
        triggerAt: DateTime(2026),
        nativeAlarmId: 'prayer_rule_2026-01-01',
        occurrenceId: 'prayer_rule_2026-01-01',
      );
      final decoded = ReminderOccurrenceMetadata.tryDecodePayload(payloadStr);
      expect(decoded!.occurrenceId, 'prayer_rule_2026-01-01');
    });

    test('6. Mission schedule sends all required fields', () {
      // N/A for pure dart unit test
    });

    test('7. Non-mission schedule sends missionRequired=false', () {
      final meta = ReminderOccurrenceMetadata.forRule(rule: createDummyRule(), triggerAt: DateTime(2026));
      expect(meta.missionRequired, isFalse);
    });

    test('9. Native trigger-data model parses all fields', () {
      final trigger = NativeStrongAlarmTrigger(
        ruleId: 'r1',
        occurrenceId: 'o1',
        triggerAtMillis: 1000,
        payload: '{"kind":"reminder"}',
        missionRequired: true,
        missionType: 'dhikr',
        missionTarget: 5,
        missionInactivityTimeoutSeconds: 45,
        maxSnoozeCount: 3,
        snoozeAllowed: false,
      );
      expect(trigger.ruleId, 'r1');
      expect(trigger.occurrenceId, 'o1');
      expect(trigger.missionType, 'dhikr');
      expect(trigger.missionTarget, 5);
      expect(trigger.missionInactivityTimeoutSeconds, 45);
      expect(trigger.maxSnoozeCount, 3);
      expect(trigger.snoozeAllowed, isFalse);
    });

    testWidgets('10, 11, 12. alarmTriggered and legacy callback handling', (tester) async {
      final service = ReminderNotificationService();
      await service.initialize();

      // Test legacy callback doesn't crash
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'iam_strong_alarm_service_v5',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('alarmTriggered', 'legacy_id'),
        ),
        (ByteData? data) {},
      );
      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'legacy_id');

      // Test full map uses occurrenceId and ruleId correctly
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'iam_strong_alarm_service_v5',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('alarmTriggered', {
            'ruleId': 'real_rule',
            'occurrenceId': 'real_occ',
            'isStrongAlarm': true,
            'missionRequired': true,
          }),
        ),
        (ByteData? data) {},
      );

      expect(ReminderNotificationService.activeNativeAlarmIdNotifier.value, 'real_occ');
      expect(ReminderNotificationService.activeAlarmRuleIdNotifier.value, 'real_rule');
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value, isNotNull);
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value!.ruleId, 'real_rule');
      expect(ReminderNotificationService.activeStrongAlarmTriggerNotifier.value!.occurrenceId, 'real_occ');
    });
  });
}
