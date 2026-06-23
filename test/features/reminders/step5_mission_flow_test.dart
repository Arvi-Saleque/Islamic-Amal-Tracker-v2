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
  });
}
