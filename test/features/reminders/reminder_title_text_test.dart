import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_message_text.dart';

/// 2.3.9 customer: "Bangla and English mixed in many places". A reminder
/// title follows the app language when it is the app's own text.
void main() {
  final bn = lookupAppLocalizations(const Locale('bn'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('a key gives the text of the app language', () {
    expect(
      reminderTitleText(bn, 'core_reminder_dhuhr', 'Dhuhr Prayer'),
      bn.core_reminder_dhuhr,
    );
    expect(
      reminderTitleText(en, 'presetSurahYasin', 'সূরা ইয়াসিন'),
      en.presetSurahYasin,
    );
  });

  test('a stored app title without a key follows the language', () {
    expect(reminderTitleText(bn, null, 'Dhuhr Prayer'), bn.core_reminder_dhuhr);
    expect(
      reminderTitleText(bn, null, 'Evening Dhikr'),
      bn.core_reminder_evening_azkar,
    );
    expect(
      reminderTitleText(en, null, bn.core_reminder_isha),
      en.core_reminder_isha,
    );
    expect(
      reminderTitleText(bn, '', 'Daily Reflection'),
      bn.muhasabahDailyReflectionTab,
    );
  });

  test('a preset item name follows the language', () {
    expect(reminderTitleText(bn, null, 'SubhanAllah'), bn.presetSubhanAllah);
  });

  test('a title the user typed stays', () {
    expect(reminderTitleText(bn, null, 'Call mother'), 'Call mother');
    expect(reminderTitleText(bn, 'someUnknownKey', 'আমার নিজের'), 'আমার নিজের');
  });
}
