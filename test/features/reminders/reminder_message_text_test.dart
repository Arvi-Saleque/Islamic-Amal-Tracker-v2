import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_message_text.dart';

void main() {
  final bn = lookupAppLocalizations(const Locale('bn'));
  final notify = DateTime(2026, 10, 20, 6, 0);

  test('remaining time is written in Bangla hours and minutes', () {
    expect(
      formatReminderRemaining(bn, const Duration(hours: 1, minutes: 15)),
      '১ ঘণ্টা ১৫ মিনিট',
    );
    expect(
      formatReminderRemaining(bn, const Duration(minutes: 45)),
      '৪৫ মিনিট',
    );
    expect(formatReminderRemaining(bn, const Duration(hours: 2)), '২ ঘণ্টা');
  });

  test('Fajr body carries the time left until sunrise', () {
    expect(
      coreReminderBody(
        bn,
        'core_reminder_fajr',
        notifyAt: notify,
        windowEnd: notify.add(const Duration(minutes: 50)),
      ),
      'ফজরের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না। '
      'ওয়াক্ত শেষ হতে বাকি ৫০ মিনিট।',
    );
  });

  test('without a window end, or after it, the plain text is used', () {
    final plain = bn.core_reminder_dhuhr_body_plain;
    expect(coreReminderBody(bn, 'core_reminder_dhuhr'), plain);
    expect(
      coreReminderBody(
        bn,
        'core_reminder_dhuhr',
        notifyAt: notify,
        windowEnd: notify.subtract(const Duration(minutes: 1)),
      ),
      plain,
    );
  });

  test('Isha and the azkar have no countdown; unknown keys give null', () {
    expect(
      coreReminderBody(
        bn,
        'core_reminder_isha',
        notifyAt: notify,
        windowEnd: notify.add(const Duration(hours: 3)),
      ),
      bn.core_reminder_isha_body,
    );
    expect(
      coreReminderBody(bn, 'core_reminder_night_amal'),
      bn.core_reminder_night_amal_body,
    );
    expect(coreReminderBody(bn, 'something_else'), isNull);
  });

  test('jamaah body shows the jamaah time', () {
    expect(
      jamaahReminderBodyText(bn, DateTime(2026, 10, 20, 13, 30)),
      'জামাত ১:৩০-এ, প্রস্তুতি নিন।',
    );
  });
}
