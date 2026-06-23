import 'package:flutter_test/flutter_test.dart';
import '../../../lib/src/features/reminders/data/models/native_strong_alarm_session.dart';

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

      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session, isNull);
    });

    test('returns null for missing occurrenceId', () {
      final map = {'ruleId': 'r1', 'sessionToken': 't1'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for missing sessionToken', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for empty ruleId', () {
      final map = {'ruleId': '   ', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for empty occurrenceId', () {
      final map = {'ruleId': 'r1', 'occurrenceId': '   ', 'sessionToken': 't1'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for empty sessionToken', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': '   '};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for non-string ruleId', () {
      final map = {'ruleId': 123, 'occurrenceId': 'o1', 'sessionToken': 't1'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for non-string occurrenceId', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 123, 'sessionToken': 't1'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for non-string sessionToken', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 123};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for invalid state', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1', 'state': 'INVALID_STATE'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for invalid missionPhase', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1', 'missionPhase': 'INVALID_PHASE'};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('returns null for negative missionProgress', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1', 'missionProgress': -1};
      expect(NativeStrongAlarmSession.tryParse(map), isNull);
    });

    test('defaults state to RINGING if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.state, 'RINGING');
    });

    test('defaults missionPhase to NONE if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.missionPhase, 'NONE');
    });

    test('defaults missionProgress to 0 if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.missionProgress, 0);
    });

    test('defaults missionRequired to false if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.missionRequired, false);
    });

    test('defaults snoozeAllowed to true if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.snoozeAllowed, true);
    });

    test('defaults snoozeCount to 0 if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.snoozeCount, 0);
    });

    test('defaults maxSnoozeCount to 2 if missing', () {
      final map = {'ruleId': 'r1', 'occurrenceId': 'o1', 'sessionToken': 't1'};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.maxSnoozeCount, 2);
    });

    test('trims whitespace from identity fields', () {
      final map = {'ruleId': ' r1 ', 'occurrenceId': ' o1 ', 'sessionToken': ' t1 '};
      final session = NativeStrongAlarmSession.tryParse(map);
      expect(session?.ruleId, 'r1');
      expect(session?.occurrenceId, 'o1');
      expect(session?.sessionToken, 't1');
    });
  });
}
