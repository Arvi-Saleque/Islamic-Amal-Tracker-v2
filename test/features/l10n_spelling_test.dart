import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';

/// One spelling everywhere (2026-11-19, the Bangla Academy standard as
/// Prothom Alo uses it): দরুদ, জিকির, মিসওয়াক, আজকার, ইস্তিগফার, তাসবিহ,
/// তাফসির, দোয়া, শরিফ.
void main() {
  test('the Bangla texts use one spelling', () {
    final bn = lookupAppLocalizations(const Locale('bn'));
    // য় is written two ways in Unicode; both look the same.
    String same(String text) => text.replaceAll('\u09DF', '\u09AF\u09BC');
    expect(same(bn.dhikrIntervalKindIstighfar), same('ইস্তিগফার'));
    expect(same(bn.dhikrCategoryTasbih), same('তাসবিহ'));
    expect(same(bn.core_reminder_morning_azkar), same('সকালের আজকার'));
    expect(same(bn.typeDua), same('দোয়া'));
    expect(same(bn.dhikrIntervalNotifDuroodTitle), same('দরুদ শরিফ'));
    expect(same(bn.dhikrName), same('জিকিরের নাম'));
  });
}
