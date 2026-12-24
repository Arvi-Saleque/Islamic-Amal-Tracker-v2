import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/default_tracker_category_identity.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/reading/utils/reading_l10n_helper.dart';

// The "regular" amal that come with every day template (routine plan step
// 6, the user's decision 2026-11-19): each in its routine time, and never a
// second copy of something the user already has, on any page.

const _afterEveryPrayer = [
  RoutineSlot.afterFajr,
  RoutineSlot.afterDhuhr,
  RoutineSlot.afterAsr,
  RoutineSlot.afterMaghrib,
  RoutineSlot.afterIsha,
];
const _fajrMaghrib = [RoutineSlot.afterFajr, RoutineSlot.afterMaghrib];

/// One amal of the set.
class RoutineAmalItem {
  const RoutineAmalItem({
    required this.key,
    required this.section,
    required this.title,
    required this.categoryName,
    required this.categoryCreateName,
    required this.iconKey,
    required this.slots,
    this.description,
    this.targetValue,
    this.unit,
    this.aliases = const [],
    this.legacyKeys = const [],
  });

  /// Its page's canonical title key (`*L10nHelper.canonicalItemTitleKey`).
  final String key;
  final TrackerSection section;
  final String title;
  final String? description;

  /// The category's English canonical name (its default id and key).
  final String categoryName;

  /// The name a new category gets (as the page's own presets name it).
  final String categoryCreateName;
  final String iconKey;
  final List<RoutineSlot> slots;
  final double? targetValue;
  final String? unit;

  /// Other keys of the same item (an onboarding item's metadata key): it
  /// gets the missing times.
  final List<String> aliases;

  /// Keys of older items that split it up (the five "Ayatul Kursi (Fajr)"
  /// ...): they already cover its times, so nothing is added.
  final List<String> legacyKeys;

  TrackerType get trackerType => switch (section) {
    TrackerSection.dhikr => TrackerType.counter,
    TrackerSection.reading => TrackerType.readingProgress,
    _ => TrackerType.boolean,
  };

  String get colorToken => switch (section) {
    TrackerSection.dhikr => 'dhikr',
    TrackerSection.reading => 'reading',
    _ => 'amal',
  };
}

/// The set, in day order.
List<RoutineAmalItem> routineAmalSet(AppLocalizations l10n) => [
  RoutineAmalItem(
    key: 'morning_azkar',
    section: TrackerSection.dailyAmal,
    title: l10n.presetMorningAzkar,
    categoryName: 'Dua',
    categoryCreateName: l10n.presetCategoryDua,
    iconKey: 'favorite',
    slots: const [RoutineSlot.afterFajr],
  ),
  RoutineAmalItem(
    key: 'subhanallah',
    section: TrackerSection.dhikr,
    title: l10n.presetSubhanAllah,
    categoryName: 'Tasbih',
    categoryCreateName: 'Tasbih',
    iconKey: 'fingerprint',
    targetValue: 33,
    unit: 'count',
    slots: _afterEveryPrayer,
    aliases: const ['dhikr_quran_subhanallah_33'],
  ),
  RoutineAmalItem(
    key: 'alhamdulillah',
    section: TrackerSection.dhikr,
    title: l10n.presetAlhamdulillah,
    categoryName: 'Tasbih',
    categoryCreateName: 'Tasbih',
    iconKey: 'favorite',
    targetValue: 33,
    unit: 'count',
    slots: _afterEveryPrayer,
    aliases: const ['dhikr_quran_alhamdulillah_33'],
  ),
  RoutineAmalItem(
    key: 'allahu_akbar',
    section: TrackerSection.dhikr,
    title: l10n.presetAllahuAkbar,
    categoryName: 'Tasbih',
    categoryCreateName: 'Tasbih',
    iconKey: 'auto_awesome',
    targetValue: 34,
    unit: 'count',
    slots: _afterEveryPrayer,
    aliases: const ['dhikr_quran_allahu_akbar_34'],
  ),
  RoutineAmalItem(
    key: 'ayatul_kursi',
    section: TrackerSection.dailyAmal,
    title: l10n.presetAyatulKursi,
    categoryName: 'Quran',
    categoryCreateName: l10n.presetCategoryQuran,
    iconKey: 'menu_book',
    slots: _afterEveryPrayer,
    legacyKeys: const [
      'ayatul_kursi_fajr',
      'ayatul_kursi_dhuhr',
      'ayatul_kursi_asr',
      'ayatul_kursi_maghrib',
      'ayatul_kursi_isha',
    ],
  ),
  RoutineAmalItem(
    key: 'allahumma_ajirni',
    section: TrackerSection.dhikr,
    title: l10n.presetAllahummaAjirni,
    description: l10n.presetAllahummaAjirniNote,
    categoryName: 'Istighfar',
    categoryCreateName: 'Istighfar',
    iconKey: 'repeat',
    targetValue: 7,
    unit: 'count',
    slots: _fajrMaghrib,
  ),
  RoutineAmalItem(
    key: 'sayyidul_istighfar',
    section: TrackerSection.dhikr,
    title: l10n.presetSayyidulIstighfar,
    description: l10n.presetSayyidulIstighfarNote,
    categoryName: 'Istighfar',
    categoryCreateName: 'Istighfar',
    iconKey: 'repeat',
    targetValue: 1,
    unit: 'count',
    slots: _fajrMaghrib,
  ),
  RoutineAmalItem(
    key: 'la_ilaha_wahdahu',
    section: TrackerSection.dhikr,
    title: l10n.presetLaIlahaIllallahWahdahu,
    description: l10n.presetLaIlahaIllallahWahdahuNote,
    categoryName: 'Tasbih',
    categoryCreateName: 'Tasbih',
    iconKey: 'auto_awesome',
    targetValue: 10,
    unit: 'count',
    slots: _fajrMaghrib,
  ),
  RoutineAmalItem(
    key: 'subhanallahi_wa_bihamdihi',
    section: TrackerSection.dhikr,
    title: l10n.presetSubhanAllahiWaBihamdihi,
    description: l10n.presetSubhanAllahiWaBihamdihiNote,
    categoryName: 'Tasbih',
    categoryCreateName: 'Tasbih',
    iconKey: 'fingerprint',
    targetValue: 100,
    unit: 'count',
    slots: const [RoutineSlot.afterFajr],
  ),
  RoutineAmalItem(
    key: 'quran_10_minutes',
    section: TrackerSection.reading,
    title: l10n.presetDailyQuran10Min,
    categoryName: 'Quran',
    categoryCreateName: l10n.quran,
    iconKey: 'menu_book',
    targetValue: 10,
    unit: 'minutes',
    slots: const [RoutineSlot.afterFajr],
    aliases: const ['dhikr_quran_10_min'],
  ),
  RoutineAmalItem(
    key: 'duha_prayer',
    section: TrackerSection.dailyAmal,
    title: l10n.presetDuhaPrayer,
    categoryName: 'Nafl Prayer',
    categoryCreateName: l10n.presetCategoryNaflPrayer,
    iconKey: 'checklist',
    slots: const [RoutineSlot.duha],
  ),
  RoutineAmalItem(
    key: 'evening_azkar',
    section: TrackerSection.dailyAmal,
    title: l10n.presetEveningAzkar,
    categoryName: 'Dua',
    categoryCreateName: l10n.presetCategoryDua,
    iconKey: 'favorite',
    slots: const [RoutineSlot.afterMaghrib],
  ),
  RoutineAmalItem(
    key: 'baqarah_last_two',
    section: TrackerSection.dailyAmal,
    title: l10n.presetBaqarahLastTwo,
    categoryName: 'Quran',
    categoryCreateName: l10n.presetCategoryQuran,
    iconKey: 'menu_book',
    slots: const [RoutineSlot.afterIsha],
  ),
  RoutineAmalItem(
    key: 'read_surah_mulk',
    section: TrackerSection.dailyAmal,
    title: l10n.presetReadSurahMulk,
    categoryName: 'Quran',
    categoryCreateName: l10n.presetCategoryQuran,
    iconKey: 'menu_book',
    slots: const [RoutineSlot.beforeSleep],
    aliases: const ['dhikr_quran_surah_mulk'],
  ),
  RoutineAmalItem(
    key: 'surah_sajdah',
    section: TrackerSection.dailyAmal,
    title: l10n.presetSurahSajdah,
    categoryName: 'Quran',
    categoryCreateName: l10n.presetCategoryQuran,
    iconKey: 'menu_book',
    slots: const [RoutineSlot.beforeSleep],
  ),
  RoutineAmalItem(
    key: 'tahajjud_two_rakah',
    section: TrackerSection.dailyAmal,
    title: l10n.presetTahajjudTwoRakah,
    categoryName: 'Nafl Prayer',
    categoryCreateName: l10n.presetCategoryNaflPrayer,
    iconKey: 'checklist',
    slots: const [RoutineSlot.tahajjud],
  ),
];

/// What onboarding adds (the user's decision 2026-11-19): the same regular
/// set a day template brings, plus Surah Yasin and Surah Waqiah, which stay
/// for new users. In day order, so the preview reads like the day.
List<RoutineAmalItem> onboardingAmalSet(AppLocalizations l10n) {
  final yasin = RoutineAmalItem(
    key: 'surah_yasin_reminder',
    section: TrackerSection.dailyAmal,
    title: l10n.presetSurahYasin,
    categoryName: 'Quran',
    categoryCreateName: l10n.presetCategoryQuran,
    iconKey: 'menu_book',
    slots: const [RoutineSlot.afterFajr],
    aliases: const ['dhikr_quran_surah_yasin'],
  );
  final waqiah = RoutineAmalItem(
    key: 'surah_waqiah_reminder',
    section: TrackerSection.dailyAmal,
    title: l10n.presetSurahWaqiah,
    categoryName: 'Quran',
    categoryCreateName: l10n.presetCategoryQuran,
    iconKey: 'menu_book',
    slots: const [RoutineSlot.afterMaghrib],
    aliases: const ['dhikr_quran_surah_waqiah'],
  );
  return [
    for (final amal in routineAmalSet(l10n)) ...[
      amal,
      if (amal.key == 'quran_10_minutes') yasin,
      if (amal.key == 'evening_azkar') waqiah,
    ],
  ];
}

/// Duas of the dua book that are an amal of the set in the same words
/// (dua id → amal key). Adding one to the routine puts the time on that
/// amal, and an amal of the set counts a dua item of it as itself: one amal
/// is one item, in as many times as the user likes (2026-11-20).
const routineAmalDuaIds = <String, String>{
  'masnun_dua_04_save_from_hell': 'allahumma_ajirni',
  'quranic_dua_baqarah_002_255_ayatul_kursi': 'ayatul_kursi',
  // Amal challenge dhikr (2026-12-04); one dua per amal, since the dua
  // card's times invert this map.
  'masnun_dua_03_morning_evening': 'bismillahilladhi',
  'dua_ahmadullah_3': 'hasbiyallahu',
};

/// The amal key of a dua book item ([routineAmalDuaIds]), or null.
String? routineAmalKeyOfDuaItem(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['source'] != 'dua') return null;
    final duaId = decoded['duaId'];
    return duaId is String ? routineAmalDuaIds[duaId] : null;
  } catch (_) {
    return null;
  }
}

/// The routine times of each dua (dua id → times), for the dua card's
/// "রুটিনে আছে: এশার পর" (plan doc, 2026-11-21): the times of its dua book
/// item (`duaId`), and of the amal of the set it is ([routineAmalDuaIds]:
/// Ajirni, Ayatul Kursi), each time once, in the items' order.
final duaRoutineTimesProvider =
    StreamProvider<Map<String, List<RoutineTimeKey>>>((ref) {
      return ref
          .watch(trackerRepositoryProvider)
          .watchItemsByTimeKey()
          .map(duaRoutineTimes);
    });

/// [duaRoutineTimesProvider] from the items in routine times.
Map<String, List<RoutineTimeKey>> duaRoutineTimes(
  Map<RoutineTimeKey, List<TrackerItem>> itemsByTime,
) {
  final items = <String, TrackerItem>{
    for (final list in itemsByTime.values)
      for (final item in list) item.id: item,
  };
  final duaOfAmal = {
    for (final entry in routineAmalDuaIds.entries) entry.value: entry.key,
  };
  final result = <String, List<RoutineTimeKey>>{};
  for (final item in items.values) {
    final section = TrackerSection.values
        .where((section) => section.value == item.section)
        .firstOrNull;
    final duaId =
        _duaIdOf(item) ??
        (section == null
            ? null
            : duaOfAmal[routineAmalTitleKey(section, item.title)]);
    if (duaId == null) continue;
    final keys = result.putIfAbsent(duaId, () => []);
    for (final key in RoutineTimeKey.listFromValue(item.routineSlot)) {
      if (!keys.contains(key)) keys.add(key);
    }
  }
  return result;
}

String? _duaIdOf(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['source'] != 'dua') return null;
    final duaId = decoded['duaId'];
    return duaId is String ? duaId : null;
  } catch (_) {
    return null;
  }
}

/// Where an item of the set stands for this user.
enum RoutineAmalState {
  /// Not there: it is created.
  missing,

  /// There, but not in all its times: the missing times are added.
  missingTimes,

  /// There in all its times (or as the older split-up items): nothing to do.
  present,
}

/// Its page's canonical key for [title].
String routineAmalTitleKey(TrackerSection section, String title) =>
    switch (section) {
      TrackerSection.dhikr => DhikrL10nHelper.canonicalItemTitleKey(title),
      TrackerSection.reading => ReadingL10nHelper.canonicalItemTitleKey(title),
      _ => DailyAmalL10nHelper.canonicalItemTitleKey(title),
    };

String _categoryKey(TrackerSection section, String name) => switch (section) {
  TrackerSection.dhikr => DhikrL10nHelper.canonicalCategoryKey(name),
  TrackerSection.reading => ReadingL10nHelper.canonicalCategoryKey(name),
  _ => DailyAmalL10nHelper.canonicalCategoryKey(name),
};

String? _metadataKey(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    final key = decoded is Map ? decoded['key'] : null;
    return key is String ? key : null;
  } catch (_) {
    return null;
  }
}

/// What the user has of [set]: for each key, the item it matched and its
/// state. Pure, so it is tested without a database.
Map<String, (RoutineAmalState, TrackerItem?)> routineAmalStates(
  List<RoutineAmalItem> set,
  Map<TrackerSection, List<TrackerItem>> itemsBySection,
) {
  final result = <String, (RoutineAmalState, TrackerItem?)>{};
  for (final amal in set) {
    // Its page's items, and a dua book item of it, which lives on the Amal
    // page whatever page the amal is on.
    final items = [
      ...?itemsBySection[amal.section],
      if (amal.section != TrackerSection.dailyAmal)
        for (final item
            in itemsBySection[TrackerSection.dailyAmal] ??
                const <TrackerItem>[])
          if (routineAmalKeyOfDuaItem(item) == amal.key) item,
    ];
    bool matches(TrackerItem item, Iterable<String> keys) {
      final titleKey = routineAmalTitleKey(amal.section, item.title);
      final metadataKey = _metadataKey(item);
      final duaKey = routineAmalKeyOfDuaItem(item);
      return keys.contains(titleKey) ||
          (metadataKey != null && keys.contains(metadataKey)) ||
          (duaKey != null && keys.contains(duaKey));
    }

    final same = items
        .where((item) => matches(item, [amal.key, ...amal.aliases]))
        .firstOrNull;
    if (same != null) {
      final has = RoutineTimeKey.listFromValue(same.routineSlot);
      final complete = amal.slots.every(
        (slot) => has.contains(RoutineTimeKey.builtin(slot)),
      );
      result[amal.key] = (
        complete ? RoutineAmalState.present : RoutineAmalState.missingTimes,
        same,
      );
      continue;
    }
    final legacy =
        amal.legacyKeys.isNotEmpty &&
        items.any((item) => matches(item, amal.legacyKeys));
    result[amal.key] = legacy
        ? (RoutineAmalState.present, null)
        : (RoutineAmalState.missing, null);
  }
  return result;
}

final routineAmalSetServiceProvider = Provider<RoutineAmalSetService>((ref) {
  return RoutineAmalSetService(ref.watch(trackerRepositoryProvider));
});

/// Adds the set (or the part the user kept ticked).
class RoutineAmalSetService {
  const RoutineAmalSetService(this._tracker);

  final TrackerRepository _tracker;

  /// [pageItemsOnly]: an item counts only on its own page, so a dua book
  /// item (on the Amal page) is not taken for a dhikr (an amal challenge
  /// counts dhikr logs).
  Future<Map<TrackerSection, List<TrackerItem>>> _itemsBySection({
    bool pageItemsOnly = false,
    Set<TrackerSection>? sections,
  }) async => {
    for (final section in const [
      TrackerSection.dailyAmal,
      TrackerSection.dhikr,
      TrackerSection.reading,
    ])
      if (!pageItemsOnly || sections == null || sections.contains(section))
        section: await _tracker.getItems(section),
  };

  /// The user's dhikr or amal that [duaId] is ([routineAmalDuaIds]), found
  /// by its title; null when the dua is no amal of the set or the user has
  /// none (then the dua becomes its own item, as before).
  Future<TrackerItem?> amalItemForDua(String duaId) async {
    final key = routineAmalDuaIds[duaId];
    if (key == null) return null;
    final bySection = await _itemsBySection();
    for (final entry in bySection.entries) {
      for (final item in entry.value) {
        if (routineAmalTitleKey(entry.key, item.title) == key) return item;
      }
    }
    return null;
  }

  Future<Map<String, (RoutineAmalState, TrackerItem?)>> states(
    List<RoutineAmalItem> set, {
    bool pageItemsOnly = false,
  }) async => routineAmalStates(
    set,
    await _itemsBySection(
      pageItemsOnly: pageItemsOnly,
      sections: {for (final amal in set) amal.section},
    ),
  );

  /// Creates what is missing and adds missing times to what is there.
  /// Returns how many items it created or changed.
  Future<int> apply(
    List<RoutineAmalItem> picked, {
    bool pageItemsOnly = false,
  }) async {
    final states = await this.states(picked, pageItemsOnly: pageItemsOnly);
    final categoryIds = <String, String>{};
    var changed = 0;
    for (final amal in picked) {
      final (state, item) =
          states[amal.key] ?? (RoutineAmalState.missing, null);
      switch (state) {
        case RoutineAmalState.present:
          continue;
        case RoutineAmalState.missingTimes:
          final current = RoutineTimeKey.listFromValue(item!.routineSlot);
          await _tracker.setItemTimeKeys(
            trackerItemId: item.id,
            keys: [
              ...current,
              for (final slot in amal.slots)
                if (!current.contains(RoutineTimeKey.builtin(slot)))
                  RoutineTimeKey.builtin(slot),
            ],
          );
        case RoutineAmalState.missing:
          final categoryId =
              categoryIds['${amal.section.value}|'
                  '${amal.categoryName}'] ??= await _ensureCategory(
                amal,
              );
          final itemId = await _tracker.createTrackerItem(
            section: amal.section,
            categoryId: categoryId,
            title: amal.title,
            description: amal.description,
            trackerType: amal.trackerType,
            targetValue: amal.targetValue,
            unit: amal.unit,
            iconKey: amal.iconKey,
            colorToken: amal.colorToken,
          );
          await _tracker.setItemTimeKeys(
            trackerItemId: itemId,
            keys: [for (final slot in amal.slots) RoutineTimeKey.builtin(slot)],
          );
      }
      changed++;
    }
    return changed;
  }

  /// [amal]'s category id, made when the user has none of that kind (an
  /// item made outside [apply], such as an amal challenge's own card).
  Future<String> categoryIdFor(RoutineAmalItem amal) => _ensureCategory(amal);

  Future<String> _ensureCategory(RoutineAmalItem amal) async {
    final categories = await _tracker.getCategories(amal.section);
    final defaultId = defaultTrackerCategoryId(
      section: amal.section,
      canonicalName: amal.categoryName,
    );
    for (final category in categories) {
      if (category.id == defaultId) return category.id;
    }
    final key = _categoryKey(amal.section, amal.categoryName);
    for (final category in categories) {
      if (_categoryKey(amal.section, category.name) == key) return category.id;
    }
    return _tracker.createCategory(
      section: amal.section,
      name: amal.categoryCreateName,
      iconKey: amal.iconKey,
      colorToken: amal.colorToken,
    );
  }
}
