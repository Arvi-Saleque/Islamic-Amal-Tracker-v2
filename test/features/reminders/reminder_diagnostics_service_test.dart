import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_diagnostics_service.dart';

void main() {
  test('parses silent and gentle standard wake diagnostics', () {
    final diagnostic = StandardWakeDiagnostic.fromMap({
      'lastStandardWakeScheduledAt': 1000,
      'lastStandardWakeRuleId': 'silent_test',
      'lastStandardWakeNotificationId': 42,
      'lastStandardWakeTriggerAtMillis': 2000,
      'lastStandardWakeScheduleError': null,
      'lastStandardWakeRequestCode': 14242,
      'lastStandardWakePendingIntentAction':
          'com.amaltracker.app.STANDARD_WAKE',
      'lastStandardWakeFiredAt': 3000,
      'lastStandardWakeFiredRuleId': 'silent_test',
      'lastStandardWakeFiredNotificationId': 42,
      'lastStandardWakeFiredRequestCode': 14242,
      'lastStandardWakeFiredOccurrenceId': 'silent_test_2000',
      'lastStandardWakeFiredScheduledTriggerMillis': 2000,
      'lastStandardWakeWasInteractive': false,
      'lastStandardWakeWasLocked': true,
      'lastStandardFallbackPostedAt': 4000,
      'lastStandardFallbackNotificationId': 42,
      'lastStandardFallbackError': null,
      'lastStandardFallbackSkippedAlreadyActive': true,
      'lastStandardFallbackSkippedNotificationId': 42,
    });

    expect(diagnostic.hasData, isTrue);
    expect(diagnostic.lastStandardWakeRuleId, 'silent_test');
    expect(diagnostic.lastStandardWakeNotificationId, 42);
    expect(diagnostic.lastStandardWakeRequestCode, 14242);
    expect(diagnostic.lastStandardWakeFiredRequestCode, 14242);
    expect(diagnostic.lastStandardWakeFiredOccurrenceId, 'silent_test_2000');
    expect(diagnostic.firedScheduledTriggerAt, isNotNull);
    expect(diagnostic.lastStandardWakeWasInteractive, isFalse);
    expect(diagnostic.lastStandardWakeWasLocked, isTrue);
    expect(diagnostic.lastStandardFallbackNotificationId, 42);
    expect(diagnostic.lastStandardFallbackSkippedAlreadyActive, isTrue);
    expect(diagnostic.lastStandardFallbackSkippedNotificationId, 42);
    expect(diagnostic.toJson()['lastStandardWakeFiredAtIso'], isNotNull);
    expect(
      diagnostic.toJson()['lastStandardFallbackSkippedAlreadyActive'],
      isTrue,
    );
  });
}
