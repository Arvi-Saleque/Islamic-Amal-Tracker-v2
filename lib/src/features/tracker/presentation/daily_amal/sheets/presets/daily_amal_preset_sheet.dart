import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/database/routine_time_key.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/tracker_repository.dart';
import '../../utils/daily_amal_l10n_helper.dart';
import '../../../../../reminders/data/reminder_repository.dart';
import '../../../../../routine_times/presentation/routine_nudge_sync.dart';
import '../../../../../settings/data/settings_repository.dart';
import '../../models/daily_amal_preset_item.dart';
import '../../models/daily_amal_preset_pack.dart';
import 'daily_amal_preset_pack_card.dart';
import '../../../../../routine_times/data/routine_amal_set.dart';
import '../../../widgets/preset_pick_sheet.dart';
import '../../../../../../shared/widgets/layout/app_bottom_sheet.dart';

Future<void> showDailyAmalPresetSheet({
  required BuildContext context,
  required List<TrackerCategory> categories,
  required List<TrackerItem> existingItems,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => DailyAmalPresetSheet(
      categories: categories,
      existingItems: existingItems,
    ),
  );
}

class DailyAmalPresetSheet extends ConsumerWidget {
  const DailyAmalPresetSheet({
    required this.categories,
    required this.existingItems,
    super.key,
  });

  final List<TrackerCategory> categories;
  final List<TrackerItem> existingItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final packs = dailyAmalPresetPacks(l10n);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.presets,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final pack in packs) ...[
            DailyAmalPresetPackCard(
              pack: pack,
              onTap: () => _openPack(context, ref, pack),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }

  /// The pack's items to pick, each with where it stands (the same sheet
  /// as the Dhikr and Reading pages). An item the user has without some of
  /// its times gets them; a new one is made as before, with its reminder.
  Future<void> _openPack(
    BuildContext context,
    WidgetRef ref,
    DailyAmalPresetPack pack,
  ) async {
    final service = ref.read(routineAmalSetServiceProvider);
    final set = [
      for (final item in pack.items)
        RoutineAmalItem(
          key: item.key,
          section: TrackerSection.dailyAmal,
          title: item.title,
          categoryName: item.categoryName,
          categoryCreateName: item.categoryName,
          iconKey: item.iconKey,
          slots: item.routineSlots,
          legacyKeys: item.legacyKeys,
        ),
    ];
    final states = await service.states(set);
    if (!context.mounted) return;
    RoutineAmalState stateOf(int i) =>
        states[set[i].key]?.$1 ?? RoutineAmalState.missing;
    var added = false;
    await showPresetPickSheet(
      context: context,
      title: pack.title,
      rows: [
        for (var i = 0; i < set.length; i++)
          PresetPickRow(
            title: set[i].title,
            subtitle: set[i].categoryName,
            iconKey: set[i].iconKey,
            state: stateOf(i),
          ),
      ],
      onApply: (picked) async {
        await service.apply([
          for (final i in picked)
            if (stateOf(i) == RoutineAmalState.missingTimes) set[i],
        ]);
        if (!context.mounted) return;
        await _applyPreset(context, ref, [
          for (final i in picked)
            if (stateOf(i) == RoutineAmalState.missing) pack.items[i],
        ]);
        added = true;
      },
    );
    if (added && context.mounted) Navigator.of(context).pop();
  }

  Future<void> _applyPreset(
    BuildContext context,
    WidgetRef ref,
    List<DailyAmalPresetItem> selectedItems,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(trackerRepositoryProvider);
    final categoryIdsByKey = {
      for (final category in categories)
        DailyAmalL10nHelper.canonicalCategoryKey(category.name): category.id,
    };
    final existingTitleKeys = {
      for (final item in existingItems)
        DailyAmalL10nHelper.canonicalItemTitleKey(item.title),
    };

    int reminderFailedCount = 0;

    // The routine's own reminders already ring at these times: an item in
    // such a time gets no second reminder of its own (plan, 2026-11-18).
    final nudges = RoutineNudgeSettings.decode(
      await ref
          .read(settingsRepositoryProvider)
          .getSettingValue(routineNudgeSettingKey),
    );
    bool routineRemindsIt(DailyAmalPresetItem item) =>
        nudges.on &&
        item.routineSlots.isNotEmpty &&
        item.routineSlots.every(
          (slot) => !nudges.off.contains(RoutineTimeKey.builtin(slot).value),
        );

    for (final presetItem in selectedItems) {
      if (existingTitleKeys.contains(presetItem.key) ||
          presetItem.legacyKeys.any(existingTitleKeys.contains)) {
        continue;
      }

      final presetCategoryKey = DailyAmalL10nHelper.canonicalCategoryKey(
        presetItem.categoryName,
      );
      final categoryId =
          categoryIdsByKey[presetCategoryKey] ??
          await repository.createCategory(
            section: TrackerSection.dailyAmal,
            name: presetItem.categoryName,
            iconKey: presetItem.iconKey,
            colorToken: 'amal',
          );
      categoryIdsByKey[presetCategoryKey] = categoryId;

      final itemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: presetItem.title,
        trackerType: TrackerType.boolean,
        iconKey: presetItem.iconKey,
        colorToken: 'amal',
      );
      existingTitleKeys.add(presetItem.key);

      if (presetItem.routineSlots.isNotEmpty) {
        await repository.updateTrackerItemRoutineSlots(
          trackerItemId: itemId,
          slots: presetItem.routineSlots,
        );
      }
      try {
        if (presetItem.onCreated != null && !routineRemindsIt(presetItem)) {
          await presetItem.onCreated!(ref, itemId);
        }
      } catch (_) {
        reminderFailedCount++;
      }
    }

    if (context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      final message = reminderFailedCount > 0
          ? l10n.presetAddedWithReminderFailures
          : l10n.presetAdded;
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

/// The amal page's preset packs (public for tests).
List<DailyAmalPresetPack> dailyAmalPresetPacks(AppLocalizations l10n) {
  return [
    DailyAmalPresetPack(
      title: l10n.presetMiswakStarter,
      description: l10n.presetMiswakStarterDescription,
      items: [
        DailyAmalPresetItem(
          key: 'use_miswak',
          title: l10n.presetUseMiswak,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlots: const [
            RoutineSlot.afterFajr,
            RoutineSlot.afterDhuhr,
            RoutineSlot.afterAsr,
            RoutineSlot.afterMaghrib,
            RoutineSlot.afterIsha,
          ],
          legacyKeys: const [
            'miswak_fajr',
            'miswak_dhuhr',
            'miswak_asr',
            'miswak_maghrib',
            'miswak_isha',
          ],
        ),
      ],
    ),
    DailyAmalPresetPack(
      title: l10n.presetAyatulKursiStarter,
      description: l10n.presetAyatulKursiStarterDescription,
      items: [
        DailyAmalPresetItem(
          key: 'ayatul_kursi',
          title: l10n.presetAyatulKursi,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlots: const [
            RoutineSlot.afterFajr,
            RoutineSlot.afterDhuhr,
            RoutineSlot.afterAsr,
            RoutineSlot.afterMaghrib,
            RoutineSlot.afterIsha,
          ],
          legacyKeys: const [
            'ayatul_kursi_fajr',
            'ayatul_kursi_dhuhr',
            'ayatul_kursi_asr',
            'ayatul_kursi_maghrib',
            'ayatul_kursi_isha',
          ],
        ),
      ],
    ),
    DailyAmalPresetPack(
      title: l10n.presetQuranStarter,
      description: l10n.presetQuranStarterDescription,
      items: [
        DailyAmalPresetItem(
          key: 'surah_yasin_reminder',
          title: l10n.presetSurahYasin,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlots: const [RoutineSlot.afterFajr],
          onCreated: (ref, itemId) async {
            await ref
                .read(reminderRepositoryProvider)
                .savePrayerRelativeReminder(
                  targetType: ReminderTargetType.trackerItem,
                  targetId: itemId,
                  title: l10n.presetSurahYasin,
                  titleKey: 'presetSurahYasin',
                  descriptionKey: 'presetSurahYasinNote',
                  scheduleType: ReminderScheduleType.beforePrayerEnd,
                  anchorPrayer: PrayerName.fajr.value,
                  anchorOffset: 20,
                );
          },
        ),
        DailyAmalPresetItem(
          key: 'surah_waqiah_reminder',
          title: l10n.presetSurahWaqiah,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlots: const [RoutineSlot.afterMaghrib],
          onCreated: (ref, itemId) async {
            await ref
                .read(reminderRepositoryProvider)
                .savePrayerRelativeReminder(
                  targetType: ReminderTargetType.trackerItem,
                  targetId: itemId,
                  title: l10n.presetSurahWaqiah,
                  titleKey: 'presetSurahWaqiah',
                  descriptionKey: 'presetSurahWaqiahNote',
                  scheduleType: ReminderScheduleType.afterPrayerStart,
                  anchorPrayer: PrayerName.maghrib.value,
                  anchorOffset: 30,
                );
          },
        ),
        DailyAmalPresetItem(
          key: 'read_surah_mulk',
          title: l10n.presetReadSurahMulk,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          // Tirmidhi 2892: read before sleeping (as in onboarding).
          routineSlots: const [RoutineSlot.beforeSleep],
          onCreated: (ref, itemId) async {
            await ref
                .read(reminderRepositoryProvider)
                .saveFixedTimeReminder(
                  targetType: ReminderTargetType.trackerItem,
                  targetId: itemId,
                  title: l10n.presetReadSurahMulk,
                  titleKey: 'presetReadSurahMulk',
                  descriptionKey: 'presetSurahMulkNote',
                  hour: 22,
                  minute: 0,
                );
          },
        ),
      ],
    ),
    // Authentic list (preset plan step 5, 2026-11-19).
    DailyAmalPresetPack(
      title: l10n.presetDaySunnahPack,
      description: l10n.presetDaySunnahPackDescription,
      items: [
        DailyAmalPresetItem(
          key: 'duha_prayer',
          title: l10n.presetDuhaPrayer,
          categoryName: l10n.presetCategoryNaflPrayer,
          iconKey: 'checklist',
          // Muslim 720.
          routineSlots: const [RoutineSlot.duha],
        ),
        DailyAmalPresetItem(
          key: 'baqarah_last_two',
          title: l10n.presetBaqarahLastTwo,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          // Bukhari 5009: recited at night, they suffice.
          routineSlots: const [RoutineSlot.afterIsha],
        ),
        DailyAmalPresetItem(
          key: 'surah_sajdah',
          title: l10n.presetSurahSajdah,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          // Tirmidhi 2892: with Al-Mulk before sleeping.
          routineSlots: const [RoutineSlot.beforeSleep],
        ),
      ],
    ),
    DailyAmalPresetPack(
      title: l10n.presetBasicDailyStarter,
      description: l10n.presetBasicDailyStarterDescription,
      items: [
        DailyAmalPresetItem(
          key: 'give_charity',
          title: l10n.presetGiveCharity,
          categoryName: l10n.presetCategoryMasnunAmal,
          iconKey: 'favorite',
        ),
        DailyAmalPresetItem(
          key: 'help_someone',
          title: l10n.presetHelpSomeone,
          categoryName: l10n.presetCategoryMasnunAmal,
          iconKey: 'favorite',
        ),
      ],
    ),
  ];
}
