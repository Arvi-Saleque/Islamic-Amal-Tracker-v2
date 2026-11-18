import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/default_tracker_category_identity.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../tracker/data/tracker_repository.dart';
import '../presentation/models/onboarding_starter_preset.dart';

final onboardingPresetServiceProvider = Provider<OnboardingPresetService>((
  ref,
) {
  return OnboardingPresetService(
    trackerRepository: ref.watch(trackerRepositoryProvider),
  );
});

/// Adds the onboarding starter preset's tracker items.
///
/// The user's decisions (2026-10-20): one preset only (dhikr, Quran and three
/// surahs), no reminders (the 8 core reminders cover prayers, azkar and
/// bedtime; people add more themselves), no pre-filled progress, and item
/// names in the app language.
class OnboardingPresetService {
  const OnboardingPresetService({required TrackerRepository trackerRepository})
    : _trackerRepository = trackerRepository;

  final TrackerRepository _trackerRepository;

  Future<void> applyPreset(
    OnboardingStarterPreset preset, {
    required AppLocalizations l10n,
  }) async {
    for (final item in onboardingPresetItems(preset, l10n)) {
      final createdItemId = await _ensurePresetItem(item, preset);
      if (createdItemId == null) continue;
      final slots = item.routineSlots;
      if (slots != null && slots.isNotEmpty) {
        // An item the user already had keeps its routines; the preset only
        // adds its own.
        final current = (await _trackerRepository.getItems(
          item.section,
        )).where((existing) => existing.id == createdItemId).firstOrNull;
        final kept = RoutineSlot.listFromValue(current?.routineSlot);
        await _trackerRepository.updateTrackerItemRoutineSlots(
          trackerItemId: createdItemId,
          slots: [
            ...kept,
            for (final slot in slots)
              if (!kept.contains(slot)) slot,
          ],
        );
      }
    }
  }

  Future<String?> _ensurePresetItem(
    OnboardingPresetItem item,
    OnboardingStarterPreset preset,
  ) async {
    final categories = await _trackerRepository.getCategories(item.section);
    final categoryId = await _ensureCategory(item, categories);
    final existingItems = await _trackerRepository.getItems(item.section);

    final existing = existingItems.where((existing) {
      final metadata = _decodePresetMetadata(existing.metadataJson);
      final metadataKey = metadata['key'];
      if (metadataKey == item.key) {
        return true;
      }

      return _normalize(existing.title) == _normalize(item.title) &&
          existing.categoryId == categoryId;
    }).firstOrNull;

    if (existing != null) return existing.id;

    return await _trackerRepository.createTrackerItem(
      section: item.section,
      categoryId: categoryId,
      title: item.title,
      trackerType: item.trackerType,
      targetValue: item.targetValue,
      unit: item.unit,
      iconKey: item.iconKey,
      colorToken: item.colorToken,
      metadataJson: jsonEncode({
        'source': 'onboarding',
        'preset': preset.settingValue,
        'key': item.key,
      }),
    );
  }

  Future<String> _ensureCategory(
    OnboardingPresetItem item,
    List<TrackerCategory> categories,
  ) async {
    final defaultCategoryId = defaultTrackerCategoryId(
      section: item.section,
      canonicalName: item.categoryName,
    );

    for (final category in categories) {
      if (category.id == defaultCategoryId) {
        return category.id;
      }
    }

    for (final category in categories) {
      if (_normalize(category.name) == _normalize(item.categoryName)) {
        return category.id;
      }
    }

    return _trackerRepository.createCategory(
      section: item.section,
      name: item.categoryName,
      iconKey: item.categoryIconKey,
      colorToken: item.colorToken,
    );
  }
}

Map<String, Object?> _decodePresetMetadata(String? metadataJson) {
  if (metadataJson == null || metadataJson.trim().isEmpty) return const {};

  try {
    final decoded = jsonDecode(metadataJson);
    if (decoded is Map<String, Object?>) {
      return decoded;
    }
  } on FormatException {
    return const {};
  }

  return const {};
}

String _normalize(String value) => value.trim().toLowerCase();

/// The five "after the prayer" routine times (tasbih after every prayer,
/// Muslim 597).
const _afterEveryPrayer = [
  RoutineSlot.afterFajr,
  RoutineSlot.afterDhuhr,
  RoutineSlot.afterAsr,
  RoutineSlot.afterMaghrib,
  RoutineSlot.afterIsha,
];

/// What the preset adds, in the app language. Also shown as the preview on
/// the onboarding finish step, so the list there is exactly what is created.
List<OnboardingPresetItem> onboardingPresetItems(
  OnboardingStarterPreset preset,
  AppLocalizations l10n,
) {
  return switch (preset) {
    OnboardingStarterPreset.dhikrQuran => [
      OnboardingPresetItem.dhikr(
        key: 'dhikr_quran_subhanallah_33',
        title: l10n.onboardingItemSubhanallah,
        categoryName: 'Tasbih',
        targetValue: 33,
        routineSlots: _afterEveryPrayer,
      ),
      OnboardingPresetItem.dhikr(
        key: 'dhikr_quran_alhamdulillah_33',
        title: l10n.onboardingItemAlhamdulillah,
        categoryName: 'Tasbih',
        targetValue: 33,
        routineSlots: _afterEveryPrayer,
      ),
      OnboardingPresetItem.dhikr(
        key: 'dhikr_quran_allahu_akbar_34',
        title: l10n.onboardingItemAllahuAkbar,
        categoryName: 'Tasbih',
        targetValue: 34,
        routineSlots: _afterEveryPrayer,
      ),
      OnboardingPresetItem.dhikr(
        key: 'dhikr_quran_astaghfirullah_100',
        title: l10n.onboardingItemAstaghfirullah,
        categoryName: 'Istighfar',
        targetValue: 100,
      ),
      OnboardingPresetItem.dhikr(
        key: 'dhikr_quran_durood_100',
        title: l10n.onboardingItemDurood,
        categoryName: 'Durood',
        targetValue: 100,
      ),
      OnboardingPresetItem.reading(
        key: 'dhikr_quran_10_min',
        title: l10n.onboardingItemQuran10,
        categoryName: 'Quran',
        targetValue: 10,
        unit: 'minutes',
        routineSlots: const [RoutineSlot.afterFajr],
      ),
      OnboardingPresetItem.reading(
        key: 'dhikr_quran_hadith_1_2',
        title: l10n.onboardingItemHadith,
        categoryName: 'Hadith',
        targetValue: 2,
        unit: 'hadith_count',
        routineSlots: const [RoutineSlot.afterIsha],
      ),
      OnboardingPresetItem.reading(
        key: 'dhikr_quran_tafsir_10_min',
        title: l10n.onboardingItemTafsir10,
        categoryName: 'Tafsir',
        targetValue: 10,
        unit: 'minutes',
        routineSlots: const [RoutineSlot.afterMaghrib],
      ),
      OnboardingPresetItem.dailyAmal(
        key: 'dhikr_quran_surah_yasin',
        title: l10n.presetSurahYasin,
        categoryName: 'Quran',
        iconKey: 'menu_book',
        routineSlots: const [RoutineSlot.afterFajr],
      ),
      OnboardingPresetItem.dailyAmal(
        key: 'dhikr_quran_surah_waqiah',
        title: l10n.presetSurahWaqiah,
        categoryName: 'Quran',
        iconKey: 'menu_book',
        routineSlots: const [RoutineSlot.afterMaghrib],
      ),
      OnboardingPresetItem.dailyAmal(
        key: 'dhikr_quran_surah_mulk',
        title: l10n.presetReadSurahMulk,
        categoryName: 'Quran',
        iconKey: 'menu_book',
        routineSlots: const [RoutineSlot.beforeSleep],
      ),
    ],
  };
}

class OnboardingPresetItem {
  const OnboardingPresetItem({
    required this.key,
    required this.section,
    required this.categoryName,
    required this.title,
    required this.trackerType,
    required this.iconKey,
    required this.colorToken,
    required this.categoryIconKey,
    this.targetValue,
    this.unit,
    this.routineSlots,
  });

  const OnboardingPresetItem.dailyAmal({
    required String key,
    required String title,
    required String categoryName,
    required String iconKey,
    List<RoutineSlot>? routineSlots,
  }) : this(
         key: key,
         section: TrackerSection.dailyAmal,
         categoryName: categoryName,
         title: title,
         trackerType: TrackerType.boolean,
         iconKey: iconKey,
         colorToken: 'amal',
         categoryIconKey: 'checklist',
         routineSlots: routineSlots,
       );

  const OnboardingPresetItem.dhikr({
    required String key,
    required String title,
    required String categoryName,
    required double targetValue,
    List<RoutineSlot>? routineSlots,
  }) : this(
         key: key,
         section: TrackerSection.dhikr,
         categoryName: categoryName,
         title: title,
         trackerType: TrackerType.counter,
         targetValue: targetValue,
         unit: 'count',
         iconKey: 'repeat',
         colorToken: 'dhikr',
         categoryIconKey: 'repeat',
         routineSlots: routineSlots,
       );

  const OnboardingPresetItem.reading({
    required String key,
    required String title,
    required String categoryName,
    required double targetValue,
    required String unit,
    List<RoutineSlot>? routineSlots,
  }) : this(
         key: key,
         section: TrackerSection.reading,
         categoryName: categoryName,
         title: title,
         trackerType: TrackerType.readingProgress,
         targetValue: targetValue,
         unit: unit,
         iconKey: 'menu_book',
         colorToken: 'reading',
         categoryIconKey: 'menu_book',
         routineSlots: routineSlots,
       );

  final String key;
  final TrackerSection section;
  final String categoryName;
  final String title;
  final TrackerType trackerType;
  final String iconKey;
  final String colorToken;
  final String categoryIconKey;
  final double? targetValue;
  final String? unit;
  final List<RoutineSlot>? routineSlots;
}
