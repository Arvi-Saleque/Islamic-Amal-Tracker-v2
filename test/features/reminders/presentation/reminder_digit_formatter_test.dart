import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/widgets/reminder_digit_formatter.dart';

void main() {
  group('Reminder digit formatter', () {
    test('shows Bengali count digits in Bengali locale', () {
      expect(localizeReminderCount(0, 'bn'), '০');
      expect(localizeReminderCount(7, 'bn'), '৭');
      expect(localizeReminderCount(123, 'bn_BD'), '১২৩');
    });

    test('keeps intentional English keywords unchanged', () {
      expect(
        localizeReminderDigits('Active 12 - Reminder 7', 'bn'),
        'Active ১২ - Reminder ৭',
      );
    });

    test('shows English digits in English locale', () {
      expect(localizeReminderCount(123, 'en'), '123');

      expect(
        localizeReminderDigits('Active ১২ - Reminder ৭', 'en'),
        'Active 12 - Reminder 7',
      );
    });
  });
}
