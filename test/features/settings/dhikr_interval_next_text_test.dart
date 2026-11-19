import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_settings.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/dhikr_interval_settings_card.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  test('the next reminder says when it is tomorrow', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final now = DateTime(2026, 11, 2, 10, 13);
    String time(DateTime at) => AppTimeFormatter.formatDateTime(at, 'en');
    final soon = DateTime(2026, 11, 2, 10, 18);
    final tomorrow = DateTime(2026, 11, 3, 5, 48);
    final later = DateTime(2026, 11, 5, 5, 48);

    expect(
      dhikrIntervalNextText(en, soon, now),
      'Next reminder: ${time(soon)}',
    );
    expect(
      dhikrIntervalNextText(en, tomorrow, now),
      'Next reminder: tomorrow ${time(tomorrow)}',
    );
    expect(
      dhikrIntervalNextText(en, later, now),
      'Next reminder: Nov 5, ${time(later)}',
    );

    final bn = lookupAppLocalizations(const Locale('bn'));
    expect(
      dhikrIntervalNextText(bn, DateTime(2026, 11, 3, 5, 48), now),
      startsWith('পরের রিমাইন্ডার: আগামীকাল '),
    );
  });

  test('paused names: one kind or both', () {
    final bn = lookupAppLocalizations(const Locale('bn'));
    expect(dhikrIntervalPausedNames(bn, {DhikrIntervalKind.durood}), 'দরুদ');
    expect(
      dhikrIntervalPausedNames(bn, {DhikrIntervalKind.istighfar}),
      'ইস্তিগফার',
    );
    expect(
      dhikrIntervalPausedNames(bn, {
        DhikrIntervalKind.durood,
        DhikrIntervalKind.istighfar,
      }),
      'দরুদ ও ইস্তিগফার',
    );
  });
}
