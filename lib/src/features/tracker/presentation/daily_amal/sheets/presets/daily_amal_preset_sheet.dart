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

    for (final presetItem in selectedItems) {
      final presetItemKey = DailyAmalL10nHelper.canonicalItemTitleKey(
        presetItem.title,
      );
      if (existingTitleKeys.contains(presetItemKey)) {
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
      if (presetItem.routineSlot != null) {
        await repository.updateRoutineSlot(
          itemId,
          presetItem.routineSlot!.value,
        );
      }
      if (presetItem.onCreated != null) {
        await presetItem.onCreated!(ref, itemId);
      }
      existingTitleKeys.add(presetItemKey);
    }

    if (context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(SnackBar(content: Text(l10n.presetAdded)));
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
          title: l10n.presetMiswakFajr,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterFajr,
        ),
        DailyAmalPresetItem(
          title: l10n.presetMiswakDhuhr,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterDhuhr,
        ),
        DailyAmalPresetItem(
          title: l10n.presetMiswakAsr,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterAsr,
        ),
        DailyAmalPresetItem(
          title: l10n.presetMiswakMaghrib,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          routineSlot: RoutineSlot.afterMaghrib,
        ),
        DailyAmalPresetItem(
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
          title: l10n.presetAyatulKursiFajr,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterFajr,
        ),
        DailyAmalPresetItem(
          title: l10n.presetAyatulKursiDhuhr,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterDhuhr,
        ),
        DailyAmalPresetItem(
          title: l10n.presetAyatulKursiAsr,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterAsr,
        ),
        DailyAmalPresetItem(
          title: l10n.presetAyatulKursiMaghrib,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
          routineSlot: RoutineSlot.afterMaghrib,
        ),
        DailyAmalPresetItem(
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
                  scheduleType: ReminderScheduleType.beforePrayerEnd,
                  anchorPrayer: PrayerName.fajr.value,
                  anchorOffset: 20,
                );
          },
        ),
        DailyAmalPresetItem(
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
                  scheduleType: ReminderScheduleType.afterPrayerStart,
                  anchorPrayer: PrayerName.maghrib.value,
                  anchorOffset: 30,
                );
          },
        ),
        DailyAmalPresetItem(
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
          title: l10n.presetGiveCharity,
          categoryName: l10n.presetCategoryMasnunAmal,
          iconKey: 'favorite',
        ),
        DailyAmalPresetItem(
          title: l10n.presetHelpSomeone,
          categoryName: l10n.presetCategoryMasnunAmal,
          iconKey: 'favorite',
        ),
      ],
    ),
  ];
}
