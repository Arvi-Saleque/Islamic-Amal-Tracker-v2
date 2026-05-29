import '../../../core/database/app_database.dart';

int snoozeMinutesForRule(ReminderRule rule) {
  return snoozeMinutesForPolicyValue(rule.snoozePolicy);
}

int snoozeMinutesForPolicyValue(String? snoozePolicy) {
  return switch (snoozePolicy) {
    'ten_minutes' => 10,
    'five_minutes' => 5,
    _ => 5,
  };
}
