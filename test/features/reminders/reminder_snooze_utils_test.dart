import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_snooze_utils.dart';

void main() {
  group('snoozeMinutesForPolicyValue', () {
    test('maps known snooze policies to minutes', () {
      expect(snoozeMinutesForPolicyValue(SnoozePolicy.fiveMinutes.value), 5);
      expect(snoozeMinutesForPolicyValue(SnoozePolicy.tenMinutes.value), 10);
    });

    test(
      'falls back to five minutes for disabled, null, and unknown values',
      () {
        expect(snoozeMinutesForPolicyValue(SnoozePolicy.disabled.value), 5);
        expect(snoozeMinutesForPolicyValue(null), 5);
        expect(snoozeMinutesForPolicyValue('custom'), 5);
      },
    );
  });
}
