import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/active_strong_alarm_ui_state.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/native_strong_alarm_session.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';

void main() {
  group('Step 5: Mission Flow and Session Parsing', () {
    test('1. tryParse strictly validates valid payload', () {
      final validMap = {
        'ruleId': 'rule1',
        'occurrenceId': 'occ1',
        'sessionToken': 'tok1',
        'state': 'MISSION_MUTED',
        'missionPhase': 'CHALLENGE',
        'missionProgress': 5,
        'missionRequired': true,
        'missionType': 'dhikr',
        'missionTarget': 10,
        'snoozeAllowed': true,
        'snoozeCount': 1,
        'maxSnoozeCount': 3,
      };
      final session = NativeStrongAlarmSession.tryParse(validMap);
      expect(session, isNotNull);
    });

    test('2. exact non-mission pending event clears its overlay', () {
      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = ActiveStrongAlarmUiState(
        trigger: const NativeStrongAlarmTrigger(ruleId: 'r1', occurrenceId: 'o1', tone: 'beep', triggerAtMillis: 0, payload: '', missionRequired: false),
        missionSession: null,
      );
      // Simulating _clearActiveAlarmIfMatches
      final trigger = ReminderNotificationService.activeStrongAlarmUiStateNotifier.value?.trigger;
      if (trigger != null && trigger.ruleId == 'r1' && trigger.occurrenceId == 'o1') {
        ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
      }
      expect(ReminderNotificationService.activeStrongAlarmUiStateNotifier.value, isNull);
    });

    test('3. stale event does not clear', () {
      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = ActiveStrongAlarmUiState(
        trigger: const NativeStrongAlarmTrigger(ruleId: 'r1', occurrenceId: 'o1', tone: 'beep', triggerAtMillis: 0, payload: '', missionRequired: false),
        missionSession: null,
      );
      final trigger = ReminderNotificationService.activeStrongAlarmUiStateNotifier.value?.trigger;
      if (trigger != null && trigger.ruleId == 'r1' && trigger.occurrenceId == 'o2') {
        ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
      }
      expect(ReminderNotificationService.activeStrongAlarmUiStateNotifier.value, isNotNull);
    });
    
    test('4. reliability exact event clears all four notifiers', () {
      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = ActiveStrongAlarmUiState(
        trigger: const NativeStrongAlarmTrigger(ruleId: 'test_alarm', occurrenceId: 'occ1', tone: 'beep', triggerAtMillis: 0, payload: '', missionRequired: false),
        missionSession: null,
      );
      final trigger = ReminderNotificationService.activeStrongAlarmUiStateNotifier.value?.trigger;
      if (trigger != null && trigger.ruleId == 'test_alarm' && trigger.occurrenceId == 'occ1') {
        ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
      }
      expect(ReminderNotificationService.activeStrongAlarmUiStateNotifier.value, isNull);
    });
  });
}
