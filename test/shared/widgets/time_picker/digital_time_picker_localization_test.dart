import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/time_picker/digital_time_picker.dart';

void main() {
  group('localizeDigitalTimePickerText', () {
    test('shows Bengali digits for Bengali locale', () {
      expect(localizeDigitalTimePickerText('09:05', 'bn'), '০৯:০৫');

      expect(localizeDigitalTimePickerText('11:30 PM', 'bn_BD'), '১১:৩০ PM');
    });

    test('keeps intentional English keywords unchanged', () {
      expect(
        localizeDigitalTimePickerText('Reminder 09:05 PM', 'bn'),
        'Reminder ০৯:০৫ PM',
      );
    });

    test('shows English digits for English locale', () {
      expect(localizeDigitalTimePickerText('০৯:০৫ PM', 'en'), '09:05 PM');
    });
  });
}
