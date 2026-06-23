import 'package:flutter_test/flutter_test.dart';
import '../../../lib/src/features/reminders/data/models/native_strong_alarm_session.dart';
import '../../../lib/src/features/reminders/data/models/active_strong_alarm_ui_state.dart';
import '../../../lib/src/features/reminders/data/reminder_occurrence_metadata.dart';
import 'package:flutter/material.dart';

void main() {
  group('NativeStrongAlarmSession Parsing', () {
    test('parses correctly with all fields', () {
      final map = {
        'ruleId': 'r1',
        'occurrenceId': 'o1',
        'sessionToken': 't1',
        'state': 'RINGING',
        'missionPhase': 'NONE',
        'missionProgress': 0,
        'missionRequired': true,
        'missionType': 'dhikr',
        'missionTarget': 10,
        'snoozeAllowed': true,
        'snoozeCount': 0,
        'maxSnoozeCount': 2,
      };

      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session, isNotNull);
      expect(session!.ruleId, 'r1');
      expect(session.missionRequired, true);
      expect(session.state, 'RINGING');
      expect(session.missionPhase, 'NONE');
    });

    test('returns null for missing required identity', () {
      final map = {
        'occurrenceId': 'o1',
        'sessionToken': 't1',
      };
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for missing state', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for missing missionPhase', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1', 'state': 'RINGING'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('defaults missionRequired to false if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1', 'state': 'RINGING', 'missionPhase': 'NONE'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.missionRequired, false);
    });

    test('defaults snoozeAllowed to true if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1', 'state': 'RINGING', 'missionPhase': 'NONE'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.snoozeAllowed, true);
    });

    test('defaults snoozeCount to 0 if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1', 'state': 'RINGING', 'missionPhase': 'NONE'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.snoozeCount, 0);
    });

    test('defaults maxSnoozeCount to 2 if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1', 'state': 'RINGING', 'missionPhase': 'NONE'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.maxSnoozeCount, 2);
    });

    test('trims whitespace from identity fields', () {
      final map = {'ruleId': ' r1 ', 'occurrenceId': ' o1 ', 'sessionToken': ' t1 ', 'state': 'RINGING', 'missionPhase': 'NONE'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.ruleId, 'r1');
      expect(session?.occurrenceId, 'o1');
      expect(session?.sessionToken, 't1');
    });
  });

  group('ActiveStrongAlarmUiState', () {
    test('equality works as expected', () {
      final trigger1 = NativeStrongAlarmTrigger(ruleId: 'r1', occurrenceId: 'o1', triggerAtMillis: 100, payload: 'p1');
      final trigger2 = NativeStrongAlarmTrigger(ruleId: 'r1', occurrenceId: 'o1', triggerAtMillis: 100, payload: 'p1');
      final trigger3 = NativeStrongAlarmTrigger(ruleId: 'r2', occurrenceId: 'o2', triggerAtMillis: 200, payload: 'p2');

      final state1 = ActiveStrongAlarmUiState(trigger: trigger1);
      final state2 = ActiveStrongAlarmUiState(trigger: trigger2);
      final state3 = ActiveStrongAlarmUiState(trigger: trigger3);

      expect(state1.trigger.ruleId, equals(state2.trigger.ruleId));
      expect(state1.trigger.occurrenceId, equals(state2.trigger.occurrenceId));
      expect(state1.trigger.ruleId, isNot(equals(state3.trigger.ruleId)));
    });
  });
}
