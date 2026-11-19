import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/tracker_repository.dart';
import '../../models/reading_preset_item.dart';
import '../../models/reading_preset_pack.dart';
import '../../utils/reading_l10n_helper.dart';
import 'reading_preset_pack_card.dart';

Future<void> showReadingPresetSheet({
  required BuildContext context,
  required List<TrackerCategory> categories,
  required List<TrackerItem> existingItems,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => ReadingPresetSheet(
      categories: categories,
      existingItems: existingItems,
    ),
  );
}

class ReadingPresetSheet extends ConsumerWidget {
  const ReadingPresetSheet({
    required this.categories,
    required this.existingItems,
    super.key,
  });

  final List<TrackerCategory> categories;
  final List<TrackerItem> existingItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final packs = readingPresetPacks(l10n);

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
            ReadingPresetPackCard(
              pack: pack,
              onTap: () => _addPack(context, ref, pack, l10n),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _addPack(
    BuildContext context,
    WidgetRef ref,
    ReadingPresetPack pack,
    AppLocalizations l10n,
  ) async {
    final repository = ref.read(trackerRepositoryProvider);

    // Build a map of existing categories by canonical key to avoid duplicates
    final existingCategoriesByCanonical = {
      for (final cat in categories)
        ReadingL10nHelper.canonicalCategoryKey(cat.name): cat.id,
    };

    // Track existing items by their canonical title key to prevent duplicates
    final existingTitleKeys = existingItems
        .map((e) => ReadingL10nHelper.canonicalItemTitleKey(e.title))
        .toSet();

    // To track categories created during this batch
    final categoryIdsByKey = <String, String>{};

    for (final presetItem in pack.items) {
      final presetItemKey = ReadingL10nHelper.canonicalItemTitleKey(
        presetItem.title,
      );

      // Skip if this item title already exists
      if (existingTitleKeys.contains(presetItemKey)) {
        continue;
      }

      final presetCategoryKey = ReadingL10nHelper.canonicalCategoryKey(
        presetItem.categoryName,
      );
      String? categoryId =
          existingCategoriesByCanonical[presetCategoryKey] ??
          categoryIdsByKey[presetCategoryKey];

      // Create the category if it doesn't exist
      if (categoryId == null) {
        categoryId = await repository.createCategory(
          section: TrackerSection.reading,
          name: presetItem.categoryName,
          iconKey: 'menu_book', // Default category icon for reading
          colorToken: 'reading',
        );
        categoryIdsByKey[presetCategoryKey] = categoryId;
      }

      // Create the Reading item
      final itemId = await repository.createTrackerItem(
        section: TrackerSection.reading,
        categoryId: categoryId,
        title: presetItem.title,
        trackerType: TrackerType.readingProgress,
        targetValue: presetItem.targetValue,
        unit: presetItem.unit,
        iconKey: 'menu_book',
        colorToken: 'reading',
      );
      if (presetItem.routineSlots.isNotEmpty) {
        await repository.updateTrackerItemRoutineSlots(
          trackerItemId: itemId,
          slots: presetItem.routineSlots,
        );
      }
      existingTitleKeys.add(presetItemKey);
    }

    if (context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.presetAdded)));
    }
  }
}

/// The reading page's preset packs (public for tests). Times match the
/// onboarding preset: Quran after Fajr, tafsir after Maghrib, hadith after
/// Isha.
List<ReadingPresetPack> readingPresetPacks(AppLocalizations l10n) {
  return [
    ReadingPresetPack(
      title: l10n.presetBasicReading,
      description: l10n.presetBasicReadingDescription,
      items: [
        ReadingPresetItem(
          title: l10n.presetDailyQuran10Min,
          categoryName: l10n.quran,
          targetValue: 10,
          unit: 'minutes',
          routineSlots: const [RoutineSlot.afterFajr],
        ),
        ReadingPresetItem(
          title: l10n.presetHadith1_2,
          categoryName: l10n.hadith,
          targetValue: 2,
          unit: 'hadith_count',
          routineSlots: const [RoutineSlot.afterIsha],
        ),
        ReadingPresetItem(
          title: l10n.presetTafsir10Min,
          categoryName: l10n.tafsir,
          targetValue: 10,
          unit: 'minutes',
          routineSlots: const [RoutineSlot.afterMaghrib],
        ),
      ],
    ),
    ReadingPresetPack(
      title: l10n.presetQuranStarter,
      description: l10n.presetQuranStarterDescription,
      items: [
        ReadingPresetItem(
          title: l10n.presetReadOnePageQuran,
          categoryName: l10n.quran,
          targetValue: 1,
          unit: 'pages',
          routineSlots: const [RoutineSlot.afterFajr],
        ),
        ReadingPresetItem(
          title: l10n.presetReviewShortSurah,
          categoryName: l10n.quran,
          targetValue: 1,
          unit: 'surah',
        ),
        ReadingPresetItem(
          title: l10n.presetListenQuranRecitation,
          categoryName: l10n.quran,
          targetValue: 10,
          unit: 'minutes',
        ),
      ],
    ),
  ];
}
