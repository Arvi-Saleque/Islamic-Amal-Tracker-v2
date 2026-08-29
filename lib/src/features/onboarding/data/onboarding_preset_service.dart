import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/default_tracker_category_identity.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../reminders/data/reminder_repository.dart';
import '../presentation/models/onboarding_starter_preset.dart';

final onboardingPresetServiceProvider = Provider<OnboardingPresetService>((
  ref,
) {
  return OnboardingPresetService(
    trackerRepository: ref.watch(trackerRepositoryProvider),
    reminderRepository: ref.watch(reminderRepositoryProvider),
  );
});

class OnboardingPresetService {
  const OnboardingPresetService({
    required TrackerRepository trackerRepository,
    required ReminderRepository reminderRepository,
  }) : _trackerRepository = trackerRepository,
       _reminderRepository = reminderRepository;

  final TrackerRepository _trackerRepository;
  final ReminderRepository _reminderRepository;

  Future<void> applyPreset(OnboardingStarterPreset preset) async {
    for (final item in _presetItems(preset)) {
      final createdItemId = await _ensurePresetItem(item, preset);

      if (createdItemId != null) {
        // Mark as done for today if specified
        if (preset == OnboardingStarterPreset.balanced) {
          if (item.key == 'balanced_miswak' ||
              item.key == 'balanced_dua_parents') {
            await _trackerRepository.setDailyAmalCompletion(
              trackerItemId: createdItemId,
              date: DateTime.now(),
              isCompleted: true,
            );
          } else if (item.key == 'balanced_istighfar') {
            await _trackerRepository.setDhikrCount(
              trackerItemId: createdItemId,
              date: DateTime.now(),
              completedCount: 70,
              targetCount: 100,
            );
          } else if (item.key == 'balanced_durood') {
            await _trackerRepository.setDhikrCount(
              trackerItemId: createdItemId,
              date: DateTime.now(),
              completedCount: 30,
              targetCount: 100,
            );
          } else if (item.key == 'balanced_quran_10_min') {
            await _trackerRepository.setReadingProgress(
              trackerItemId: createdItemId,
              date: DateTime.now(),
              readingType: ReadingType.quran,
              completedValue: 5,
              unit: ReadingUnit.minutes,
              targetValue: 10,
            );
          } else if (item.key == 'balanced_tafsir_10_min') {
            await _trackerRepository.setReadingProgress(
              trackerItemId: createdItemId,
              date: DateTime.now(),
              readingType: ReadingType.tafsir,
              completedValue: 10,
              unit: ReadingUnit.minutes,
              targetValue: 10,
            );
          }
        }

        // Add to routine slots if specified
        if (item.routineSlots != null && item.routineSlots!.isNotEmpty) {
          await _trackerRepository.updateTrackerItemRoutineSlots(
            trackerItemId: createdItemId,
            slots: item.routineSlots!,
          );
        }

        // Set silent reminders if specified
        if (item.reminderHour != null && item.reminderMinute != null) {
          await _reminderRepository.saveFixedTimeReminder(
            targetType: ReminderTargetType.trackerItem,
            targetId: createdItemId,
            title: item.title,
            hour: item.reminderHour!,
            minute: item.reminderMinute!,
            tone: ReminderTone.defaultTone,
            deliveryMode: DeliveryMode.silentNotification,
          );
        }
      }
    }

    // Seed default Masnun Duas in Routines
    if (preset == OnboardingStarterPreset.balanced) {
      await _trackerRepository.addDuaToRoutineById(
        'masnun_dua_03_morning_evening',
        RoutineSlot.afterFajr,
      );
      await _trackerRepository.addDuaToRoutineById(
        'masnun_dua_04_save_from_hell',
        RoutineSlot.afterMaghrib,
      );
    }
  }

  Future<String?> _ensurePresetItem(
    _PresetTrackerItem item,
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
      description: item.description,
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
    _PresetTrackerItem item,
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

List<_PresetTrackerItem> _presetItems(OnboardingStarterPreset preset) {
  return switch (preset) {
    OnboardingStarterPreset.balanced => const [
      _PresetTrackerItem.dailyAmal(
        key: 'balanced_miswak',
        title: 'use miswak',
        categoryName: 'Miswak',
        iconKey: 'checklist',
        routineSlots: [
          RoutineSlot.afterFajr,
          RoutineSlot.afterAsr,
          RoutineSlot.afterMaghrib,
          RoutineSlot.afterIsha,
        ],
      ),
      _PresetTrackerItem.dailyAmal(
        key: 'balanced_surah_mulk',
        title: 'read surah mulk',
        categoryName: 'Quran',
        iconKey: 'menu_book',
        routineSlots: [RoutineSlot.beforeSleep],
        reminderHour: 21,
        reminderMinute: 30,
      ),
      _PresetTrackerItem.dailyAmal(
        key: 'balanced_dua_parents',
        title: 'make dua for parents',
        categoryName: 'Parents',
        iconKey: 'checklist',
        routineSlots: [RoutineSlot.afterFajr],
      ),
      _PresetTrackerItem.dailyAmal(
        key: 'balanced_two_rakah_nafl',
        title: 'two rakah nafl',
        categoryName: 'Nafl Prayer',
        iconKey: 'checklist',
        routineSlots: [RoutineSlot.afterDhuhr],
        reminderHour: 14,
        reminderMinute: 0,
      ),
      _PresetTrackerItem.dailyAmal(
        key: 'balanced_read_quran_page',
        title: 'read one page quran',
        categoryName: 'Quran',
        iconKey: 'menu_book',
      ),
      _PresetTrackerItem.dailyAmal(
        key: 'balanced_listen_quran',
        title: 'listen to quran recitation',
        categoryName: 'Quran',
        iconKey: 'menu_book',
      ),
      _PresetTrackerItem.dhikr(
        key: 'balanced_morning_dhikr',
        title: 'Morning dhikr',
        categoryName: 'Morning Dhikr',
        targetValue: 1,
        routineSlots: [RoutineSlot.afterFajr],
        reminderHour: 7,
        reminderMinute: 0,
      ),
      _PresetTrackerItem.dhikr(
        key: 'balanced_evening_dhikr',
        title: 'Evening dhikr',
        categoryName: 'Evening Dhikr',
        targetValue: 1,
        routineSlots: [RoutineSlot.afterAsr],
        reminderHour: 17,
        reminderMinute: 30,
      ),
      _PresetTrackerItem.reading(
        key: 'balanced_quran_10_min',
        title: 'Quran 10 minutes',
        categoryName: 'Quran',
        targetValue: 10,
        unit: 'minutes',
        routineSlots: [RoutineSlot.afterFajr],
        reminderHour: 6,
        reminderMinute: 30,
      ),
      _PresetTrackerItem.reading(
        key: 'balanced_hadith_1_2',
        title: 'Hadith 1-2',
        categoryName: 'Hadith',
        targetValue: 2,
        unit: 'hadith_count',
        routineSlots: [RoutineSlot.afterAsr],
        reminderHour: 17,
        reminderMinute: 0,
      ),
      _PresetTrackerItem.reading(
        key: 'balanced_tafsir_10_min',
        title: 'Tafsir 10 minutes',
        categoryName: 'Tafsir',
        targetValue: 10,
        unit: 'minutes',
        routineSlots: [RoutineSlot.beforeSleep],
        reminderHour: 22,
        reminderMinute: 0,
      ),
      _PresetTrackerItem.dhikr(
        key: 'balanced_istighfar',
        title: 'Istighfar',
        categoryName: 'Istighfar',
        targetValue: 100,
        routineSlots: [RoutineSlot.afterFajr, RoutineSlot.afterMaghrib],
      ),
      _PresetTrackerItem.dhikr(
        key: 'balanced_durood',
        title: 'Durood',
        categoryName: 'Durood',
        targetValue: 100,
        routineSlots: [RoutineSlot.afterIsha],
      ),
      _PresetTrackerItem.reflection(
        key: 'balanced_good_character_reflection',
        title: 'Good character reflection',
        categoryName: 'Good Character',
      ),
    ],
    OnboardingStarterPreset.prayerFocused => const [
      _PresetTrackerItem.dailyAmal(
        key: 'prayer_focused_sunnah_awareness',
        title: 'Sunnah awareness',
        categoryName: 'Nafl Prayer',
        iconKey: 'checklist',
      ),
      _PresetTrackerItem.dailyAmal(
        key: 'prayer_focused_witr',
        title: 'Witr',
        categoryName: 'Nafl Prayer',
        iconKey: 'checklist',
      ),
      _PresetTrackerItem.dailyAmal(
        key: 'prayer_focused_kaza_review',
        title: 'Review kaza target',
        categoryName: 'Nafl Prayer',
        iconKey: 'checklist',
      ),
    ],
    OnboardingStarterPreset.dhikrQuran => const [
      _PresetTrackerItem.dhikr(
        key: 'dhikr_quran_subhanallah_33',
        title: 'SubhanAllah',
        categoryName: 'Tasbih',
        targetValue: 33,
      ),
      _PresetTrackerItem.dhikr(
        key: 'dhikr_quran_alhamdulillah_33',
        title: 'Alhamdulillah',
        categoryName: 'Tasbih',
        targetValue: 33,
      ),
      _PresetTrackerItem.dhikr(
        key: 'dhikr_quran_allahu_akbar_34',
        title: 'Allahu Akbar',
        categoryName: 'Tasbih',
        targetValue: 34,
      ),
      _PresetTrackerItem.dhikr(
        key: 'dhikr_quran_astaghfirullah_100',
        title: 'Astaghfirullah',
        categoryName: 'Istighfar',
        targetValue: 100,
      ),
      _PresetTrackerItem.dhikr(
        key: 'dhikr_quran_durood_100',
        title: 'Durood',
        categoryName: 'Durood',
        targetValue: 100,
      ),
      _PresetTrackerItem.reading(
        key: 'dhikr_quran_10_min',
        title: 'Quran 10 minutes',
        categoryName: 'Quran',
        targetValue: 10,
        unit: 'minutes',
      ),
      _PresetTrackerItem.reading(
        key: 'dhikr_quran_hadith_1_2',
        title: 'Hadith 1-2',
        categoryName: 'Hadith',
        targetValue: 2,
        unit: 'hadith_count',
      ),
      _PresetTrackerItem.reading(
        key: 'dhikr_quran_tafsir_10_min',
        title: 'Tafsir 10 minutes',
        categoryName: 'Tafsir',
        targetValue: 10,
        unit: 'minutes',
      ),
    ],
    OnboardingStarterPreset.studentBusy => const [
      _PresetTrackerItem.dailyAmal(
        key: 'student_busy_fajr_check',
        title: 'Fajr prayer check',
        categoryName: 'Nafl Prayer',
        iconKey: 'checklist',
      ),
      _PresetTrackerItem.dhikr(
        key: 'student_busy_short_morning_dhikr',
        title: 'Short morning dhikr',
        categoryName: 'Morning Dhikr',
        targetValue: 1,
      ),
      _PresetTrackerItem.reading(
        key: 'student_busy_quran_5_minutes',
        title: 'Quran 5 minutes',
        categoryName: 'Quran',
        targetValue: 5,
        unit: 'minutes',
      ),
      _PresetTrackerItem.dailyAmal(
        key: 'student_busy_one_good_deed',
        title: 'One good deed',
        categoryName: 'Good Character',
        iconKey: 'checklist',
      ),
      _PresetTrackerItem.reflection(
        key: 'student_busy_night_reflection',
        title: 'Night reflection',
        categoryName: 'Time Wasting',
      ),
    ],
  };
}

class _PresetTrackerItem {
  const _PresetTrackerItem({
    required this.key,
    required this.section,
    required this.categoryName,
    required this.title,
    required this.trackerType,
    required this.iconKey,
    required this.colorToken,
    required this.categoryIconKey,
    this.description,
    this.targetValue,
    this.unit,
    this.routineSlots,
    this.reminderHour,
    this.reminderMinute,
  });

  const _PresetTrackerItem.dailyAmal({
    required String key,
    required String title,
    required String categoryName,
    required String iconKey,
    String? description,
    List<RoutineSlot>? routineSlots,
    int? reminderHour,
    int? reminderMinute,
  }) : this(
         key: key,
         section: TrackerSection.dailyAmal,
         categoryName: categoryName,
         title: title,
         trackerType: TrackerType.boolean,
         iconKey: iconKey,
         colorToken: 'amal',
         categoryIconKey: 'checklist',
         description: description,
         routineSlots: routineSlots,
         reminderHour: reminderHour,
         reminderMinute: reminderMinute,
       );

  const _PresetTrackerItem.dhikr({
    required String key,
    required String title,
    required String categoryName,
    required double targetValue,
    List<RoutineSlot>? routineSlots,
    int? reminderHour,
    int? reminderMinute,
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
         reminderHour: reminderHour,
         reminderMinute: reminderMinute,
       );

  const _PresetTrackerItem.reading({
    required String key,
    required String title,
    required String categoryName,
    required double targetValue,
    required String unit,
    List<RoutineSlot>? routineSlots,
    int? reminderHour,
    int? reminderMinute,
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
         reminderHour: reminderHour,
         reminderMinute: reminderMinute,
       );

  const _PresetTrackerItem.reflection({
    required String key,
    required String title,
    required String categoryName,
  }) : this(
         key: key,
         section: TrackerSection.gunah,
         categoryName: categoryName,
         title: title,
         trackerType: TrackerType.reflection,
         iconKey: 'lock',
         colorToken: 'reflection',
         categoryIconKey: 'lock',
       );

  final String key;
  final TrackerSection section;
  final String categoryName;
  final String title;
  final TrackerType trackerType;
  final String iconKey;
  final String colorToken;
  final String categoryIconKey;
  final String? description;
  final double? targetValue;
  final String? unit;
  final List<RoutineSlot>? routineSlots;
  final int? reminderHour;
  final int? reminderMinute;
}
