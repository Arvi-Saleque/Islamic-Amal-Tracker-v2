import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/sheets/presets/daily_amal_preset_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/sheets/presets/dhikr_preset_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/widgets/arabic_name.dart';

/// Preset plan step 5 (2026-11-19): presets from the authentic list, each
/// in its routine time; the morning-evening dhikr as the user listed them.
void main() {
  final bn = lookupAppLocalizations(const Locale('bn'));
  final en = lookupAppLocalizations(const Locale('en'));
  test(
    'dhikr: after Fajr and Maghrib; SubhanAllahi wa bihamdihi after Fajr',
    () {
      final pack = dhikrPresetPacks(bn).last;
      expect(pack.title, bn.presetSunnahDhikrPack);
      // Records compare lists by identity: the times as text.
      String times(List<RoutineSlot> slots) =>
          slots.map((slot) => slot.value).join(',');
      expect(
        [
          for (final item in pack.items)
            (item.title, item.targetValue.toInt(), times(item.routineSlots)),
        ],
        [
          (bn.presetAllahummaAjirni, 7, 'after_fajr,after_maghrib'),
          (bn.presetSayyidulIstighfar, 1, 'after_fajr,after_maghrib'),
          (bn.presetLaIlahaIllallahWahdahu, 10, 'after_fajr,after_maghrib'),
          (bn.presetSubhanAllahiWaBihamdihi, 100, 'after_fajr'),
        ],
      );
    },
  );

  test('the names have the Arabic; the description the pronunciation', () {
    for (final item in dhikrPresetPacks(bn).last.items) {
      expect(hasArabicText(item.title), isTrue, reason: item.title);
      expect(startsInArabic(item.title), isFalse, reason: 'Bangla first');
      expect(item.description, contains('উচ্চারণ'), reason: item.title);
    }
    expect(bn.presetAllahummaAjirni, contains('أَجِرْنِي مِنَ النَّارِ'));
    expect(bn.presetSayyidulIstighfar, contains('أَبُوءُ لَكَ بِنِعْمَتِكَ'));
  });

  test('amal: Duha, end of Al-Baqarah after Isha, As-Sajdah before sleep', () {
    final slots = {
      for (final pack in dailyAmalPresetPacks(bn))
        for (final item in pack.items) item.key: item.routineSlots,
    };
    expect(slots['duha_prayer'], [RoutineSlot.duha]);
    expect(slots['baqarah_last_two'], [RoutineSlot.afterIsha]);
    expect(slots['surah_sajdah'], [RoutineSlot.beforeSleep]);
  });

  test('titles in both languages map to one key and translate', () {
    for (final l10n in [bn, en]) {
      for (final (title, key) in [
        (l10n.presetAllahummaAjirni, 'allahumma_ajirni'),
        (l10n.presetSayyidulIstighfar, 'sayyidul_istighfar'),
        (l10n.presetLaIlahaIllallahWahdahu, 'la_ilaha_wahdahu'),
        (l10n.presetSubhanAllahiWaBihamdihi, 'subhanallahi_wa_bihamdihi'),
      ]) {
        expect(DhikrL10nHelper.canonicalItemTitleKey(title), key);
      }
      for (final (title, key) in [
        (l10n.presetDuhaPrayer, 'duha_prayer'),
        (l10n.presetBaqarahLastTwo, 'baqarah_last_two'),
        (l10n.presetSurahSajdah, 'surah_sajdah'),
      ]) {
        expect(DailyAmalL10nHelper.canonicalItemTitleKey(title), key);
      }
    }
    // An item added in English shows in Bangla.
    expect(
      DhikrL10nHelper.localizeItemTitleWithL10n(bn, en.presetSayyidulIstighfar),
      bn.presetSayyidulIstighfar,
    );
    expect(
      DailyAmalL10nHelper.localizeItemTitleWithL10n(
        bn,
        en.presetBaqarahLastTwo,
      ),
      bn.presetBaqarahLastTwo,
    );
    // Both spellings of য় (precomposed and not).
    const precomposed = 'সূরা বাকারার শেষ ২ আয়াত';
    expect(
      DailyAmalL10nHelper.canonicalItemTitleKey(precomposed),
      'baqarah_last_two',
    );
  });
}
