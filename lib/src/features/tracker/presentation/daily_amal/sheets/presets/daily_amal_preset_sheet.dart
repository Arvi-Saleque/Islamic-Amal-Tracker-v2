import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/tracker_repository.dart';
import '../../utils/daily_amal_l10n_helper.dart';
import '../../../../../reminders/data/reminder_repository.dart';
import '../../models/daily_amal_preset_item.dart';
import '../../models/daily_amal_preset_pack.dart';
import 'daily_amal_preset_pack_card.dart';
import 'daily_amal_preset_selection_sheet.dart';

Future<void> showDailyAmalPresetSheet({
  required BuildContext context,
  required List<TrackerCategory> categories,
  required List<TrackerItem> existingItems,
}) {
  return showModalBottomSheet<void>(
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
    final packs = _presetPacks(l10n);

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
              onTap: () => showDailyAmalPresetSelectionSheet(
                context: context,
                pack: pack,
                categories: categories,
                existingItems: existingItems,
                onApply: (selectedItems) =>
                    _applyPreset(context, ref, selectedItems),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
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

    for (final presetItem in selectedItems) {
      if (existingTitleKeys.contains(presetItem.key)) {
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

      if (presetItem.routineSlot != null) {
        await repository.updateRoutineSlot(
          itemId,
          presetItem.routineSlot!.value,
        );
      }
      try {
        if (presetItem.onCreated != null) {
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

List<DailyAmalPresetPack> _presetPacks(AppLocalizations l10n) {
  return [
    DailyAmalPresetPack(
      title: l10n.presetMiswakStarter,
      description: l10n.presetMiswakStarterDescription,
      items: [
        DailyAmalPresetItem(
          key: 'miswak_fajr',
          title: l10n.presetMiswakFajr,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterFajr,
        ),
        DailyAmalPresetItem(
          key: 'miswak_dhuhr',
          title: l10n.presetMiswakDhuhr,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterDhuhr,
        ),
        DailyAmalPresetItem(
          key: 'miswak_asr',
          title: l10n.presetMiswakAsr,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterAsr,
        ),
        DailyAmalPresetItem(
          key: 'miswak_maghrib',
          title: l10n.presetMiswakMaghrib,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterMaghrib,
        ),
        DailyAmalPresetItem(
          key: 'miswak_isha',
          title: l10n.presetMiswakIsha,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterIsha,
        ),
      ],
    ),
    DailyAmalPresetPack(
      title: l10n.presetAyatulKursiStarter,
      description: l10n.presetAyatulKursiStarterDescription,
      items: [
        DailyAmalPresetItem(
          key: 'ayatul_kursi_fajr',
          title: l10n.presetAyatulKursiFajr,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterFajr,
        ),
        DailyAmalPresetItem(
          key: 'ayatul_kursi_dhuhr',
          title: l10n.presetAyatulKursiDhuhr,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterDhuhr,
        ),
        DailyAmalPresetItem(
          key: 'ayatul_kursi_asr',
          title: l10n.presetAyatulKursiAsr,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterAsr,
        ),
        DailyAmalPresetItem(
          key: 'ayatul_kursi_maghrib',
          title: l10n.presetAyatulKursiMaghrib,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterMaghrib,
        ),
        DailyAmalPresetItem(
          key: 'ayatul_kursi_isha',
          title: l10n.presetAyatulKursiIsha,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterIsha,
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
          routineSlot: RoutineSlot.afterFajr,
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
          routineSlot: RoutineSlot.afterMaghrib,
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
          routineSlot: RoutineSlot.afterIsha,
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
