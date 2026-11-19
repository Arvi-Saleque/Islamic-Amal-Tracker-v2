import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/data/onboarding_preset_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/presentation/models/onboarding_starter_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/sheets/presets/daily_amal_preset_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/sheets/presets/dhikr_preset_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/reading/sheets/presets/reading_preset_sheet.dart';

/// Preset quick fixes (2026-11-18): one item in several routine times,
/// Surah Mulk before sleep, built-in dhikr categories, routine times for
/// the tasbih and the reading presets.
void main() {
  final bn = lookupAppLocalizations(const Locale('bn'));
  const afterEveryPrayer = [
    RoutineSlot.afterFajr,
    RoutineSlot.afterDhuhr,
    RoutineSlot.afterAsr,
    RoutineSlot.afterMaghrib,
    RoutineSlot.afterIsha,
  ];

  group('amal presets', () {
    final packs = dailyAmalPresetPacks(bn);
    final items = [for (final pack in packs) ...pack.items];

    test('miswak and Ayatul Kursi are one item each, in all five times', () {
      for (final key in ['use_miswak', 'ayatul_kursi']) {
        final item = items.singleWhere((item) => item.key == key);
        expect(item.routineSlots, afterEveryPrayer, reason: key);
        expect(item.legacyKeys, hasLength(5), reason: key);
      }
      expect(items.where((item) => item.key.startsWith('miswak_')), isEmpty);
      expect(
        items.where((item) => item.key.startsWith('ayatul_kursi_')),
        isEmpty,
      );
    });

    test('Surah Mulk is before sleep', () {
      final mulk = items.singleWhere((item) => item.key == 'read_surah_mulk');
      expect(mulk.routineSlots, [RoutineSlot.beforeSleep]);
    });

    test('the item titles map back to their keys', () {
      for (final item in items) {
        expect(
          DailyAmalL10nHelper.canonicalItemTitleKey(item.title),
          item.key,
          reason: item.title,
        );
      }
    });

    test('both spellings of Ayatul Kursi map to one key', () {
      const decomposed = 'আয়াতুল কুরসি';
      const precomposed = 'আয়াতুল কুরসি';
      expect(
        DailyAmalL10nHelper.canonicalItemTitleKey(decomposed),
        'ayatul_kursi',
      );
      expect(
        DailyAmalL10nHelper.canonicalItemTitleKey(precomposed),
        'ayatul_kursi',
      );
      expect(
        DailyAmalL10nHelper.canonicalItemTitleKey('Ayatul Kursi'),
        'ayatul_kursi',
      );
    });
  });

  group('dhikr presets', () {
    final items = [for (final pack in dhikrPresetPacks(bn)) ...pack.items];

    test('use the built-in categories', () {
      expect(
        {for (final item in items) item.title: item.categoryName},
        {
          bn.presetSubhanAllah: 'Tasbih',
          bn.presetAlhamdulillah: 'Tasbih',
          bn.presetAllahuAkbar: 'Tasbih',
          bn.presetAstaghfirullah: 'Istighfar',
          bn.presetDuroodShareef: 'Durood',
          bn.presetAllahummaAjirni: 'Istighfar',
          bn.presetSayyidulIstighfar: 'Istighfar',
          bn.presetSubhanAllahiWaBihamdihi: 'Tasbih',
          bn.presetLaIlahaIllallahWahdahu: 'Tasbih',
        },
      );
    });

    test('the tasbih is after every prayer', () {
      final beginner = dhikrPresetPacks(bn).first.items;
      for (final item in beginner.where((i) => i.categoryName == 'Tasbih')) {
        expect(item.routineSlots, afterEveryPrayer, reason: item.title);
      }
    });
  });

  test('reading presets have routine times', () {
    final slots = {
      for (final pack in readingPresetPacks(bn))
        for (final item in pack.items) item.title: item.routineSlots,
    };
    expect(slots[bn.presetDailyQuran10Min], [RoutineSlot.afterFajr]);
    expect(slots[bn.presetReadOnePageQuran], [RoutineSlot.afterFajr]);
    expect(slots[bn.presetTafsir10Min], [RoutineSlot.afterMaghrib]);
    expect(slots[bn.presetHadith1_2], [RoutineSlot.afterIsha]);
  });

  test('onboarding: tasbih after every prayer, reading in its times', () {
    final items = onboardingPresetItems(OnboardingStarterPreset.dhikrQuran, bn);
    final slots = {for (final item in items) item.key: item.routineSlots};
    for (final key in [
      'dhikr_quran_subhanallah_33',
      'dhikr_quran_alhamdulillah_33',
      'dhikr_quran_allahu_akbar_34',
    ]) {
      expect(slots[key], afterEveryPrayer, reason: key);
    }
    expect(slots['dhikr_quran_10_min'], [RoutineSlot.afterFajr]);
    expect(slots['dhikr_quran_tafsir_10_min'], [RoutineSlot.afterMaghrib]);
    expect(slots['dhikr_quran_hadith_1_2'], [RoutineSlot.afterIsha]);
    expect(slots['dhikr_quran_astaghfirullah_100'], isNull);
    expect(slots['dhikr_quran_surah_mulk'], [RoutineSlot.beforeSleep]);
  });
}
