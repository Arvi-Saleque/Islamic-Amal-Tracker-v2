import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/widgets/reminder_digit_formatter.dart';

void main() {
  group('Reminder Sheet digit localization', () {
    test('localizes Step and Mission target digits in Bengali', () {
      expect(localizeReminderDigits('Step 1', 'bn'), 'Step ১');

      expect(localizeReminderDigits('10 Times', 'bn'), '১০ Times');

      expect(localizeReminderDigits('20 Times', 'bn_BD'), '২০ Times');

      expect(localizeReminderDigits('33 Times', 'bn'), '৩৩ Times');
    });

    test('keeps intentional English keywords unchanged', () {
      expect(
        localizeReminderDigits('Mission Step 3 - Tap Count 33 Times', 'bn'),
        'Mission Step ৩ - Tap Count ৩৩ Times',
      );
    });

    test('normalizes digits for English locale', () {
      expect(
        localizeReminderDigits('Mission Step ৩ - Tap Count ৩৩ Times', 'en'),
        'Mission Step 3 - Tap Count 33 Times',
      );
    });
  });
}
