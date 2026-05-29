import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_rule_id_utils.dart';

void main() {
  group('baseReminderRuleId', () {
    test('returns IDs without dated native suffix unchanged', () {
      expect(baseReminderRuleId('abc'), 'abc');
      expect(baseReminderRuleId('abc_def'), 'abc_def');
      expect(baseReminderRuleId('abc_2026_05_29'), 'abc_2026_05_29');
      expect(baseReminderRuleId('abc_2026-5-9'), 'abc_2026-5-9');
    });

    test('strips only a final yyyy-MM-dd suffix', () {
      expect(baseReminderRuleId('abc_2026-05-29'), 'abc');
      expect(baseReminderRuleId('abc_def_2026-05-29'), 'abc_def');
      expect(
        baseReminderRuleId('abc_2026-05-29_extra'),
        'abc_2026-05-29_extra',
      );
    });
  });
}
