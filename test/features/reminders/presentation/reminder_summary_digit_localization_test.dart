import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/widgets/reminder_digit_formatter.dart';

void main() {
  group('Reminder summary digit localization', () {
    test('localizes active count and time in Bengali', () {
      expect(
        localizeReminderDigits('3 active reminders today', 'bn'),
        '৩ active reminders today',
      );

      expect(
        localizeReminderDigits('Next at 09:05 PM', 'bn_BD'),
        'Next at ০৯:০৫ PM',
      );
    });

    test('localizes relative time and schedule definition', () {
      expect(
        localizeReminderDigits('10 minutes remaining', 'bn'),
        '১০ minutes remaining',
      );

      expect(
        localizeReminderDigits('Every 2 days at 08:30 AM', 'bn'),
        'Every ২ days at ০৮:৩০ AM',
      );
    });

    test('keeps English keywords unchanged', () {
      expect(
        localizeReminderDigits('Reminder 7 - Active 3 - Next 09:05 PM', 'bn'),
        'Reminder ৭ - Active ৩ - Next ০৯:০৫ PM',
      );
    });

    test('normalizes Bengali digits in English locale', () {
      expect(
        localizeReminderDigits('Reminder ৭ - Next ০৯:০৫ PM', 'en'),
        'Reminder 7 - Next 09:05 PM',
      );
    });
  });
}
