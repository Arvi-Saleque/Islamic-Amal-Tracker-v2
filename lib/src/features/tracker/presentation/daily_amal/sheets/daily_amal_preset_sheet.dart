import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../models/daily_amal_preset_item.dart';
import '../models/daily_amal_preset_pack.dart';

Future<void> showDailyAmalPresetSheet({
  required BuildContext context,
  required List<TrackerCategory> categories,
  required List<TrackerItem> existingItems,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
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
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final pack in packs) ...[
            PremiumActionCard(
              icon: Icons.auto_awesome_rounded,
              title: pack.title,
              subtitle: pack.description,
              accent: context.tokens.amal,
              onTap: () => _applyPreset(context, ref, pack),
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
    DailyAmalPresetPack pack,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(trackerRepositoryProvider);
    final categoryIdsByName = {
      for (final category in categories)
        category.name.toLowerCase(): category.id,
    };
    final existingTitles = {
      for (final item in existingItems) item.title.trim().toLowerCase(),
    };

    for (final presetItem in pack.items) {
      final normalizedTitle = presetItem.title.trim().toLowerCase();
      if (existingTitles.contains(normalizedTitle)) {
        continue;
      }

      final normalizedCategory = presetItem.categoryName.toLowerCase();
      final categoryId =
          categoryIdsByName[normalizedCategory] ??
          await repository.createCategory(
            section: TrackerSection.dailyAmal,
            name: presetItem.categoryName,
            iconKey: presetItem.iconKey,
            colorToken: 'amal',
          );
      categoryIdsByName[normalizedCategory] = categoryId;

      await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: presetItem.title,
        trackerType: TrackerType.boolean,
        iconKey: presetItem.iconKey,
        colorToken: 'amal',
      );
      existingTitles.add(normalizedTitle);
    }

    if (context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.presetAdded)));
    }
  }
}

List<DailyAmalPresetPack> _presetPacks(AppLocalizations l10n) {
  return [
    DailyAmalPresetPack(
      title: l10n.presetBeginnerDailyAmal,
      description: l10n.presetBeginnerDailyAmalDescription,
      items: [
        DailyAmalPresetItem(
          title: l10n.presetUseMiswak,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
        ),
        DailyAmalPresetItem(
          title: l10n.presetReadSurahMulk,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
        ),
        DailyAmalPresetItem(
          title: l10n.presetMakeDuaForParents,
          categoryName: l10n.presetCategoryDua,
          iconKey: 'checklist',
        ),
      ],
    ),
    DailyAmalPresetPack(
      title: l10n.presetSunnahRoutine,
      description: l10n.presetSunnahRoutineDescription,
      items: [
        DailyAmalPresetItem(
          title: l10n.presetMorningAzkar,
          categoryName: l10n.presetCategoryMasnunAmal,
          iconKey: 'repeat',
        ),
        DailyAmalPresetItem(
          title: l10n.presetEveningAzkar,
          categoryName: l10n.presetCategoryMasnunAmal,
          iconKey: 'repeat',
        ),
        DailyAmalPresetItem(
          title: l10n.presetTwoRakahNafl,
          categoryName: l10n.presetCategoryNaflPrayer,
          iconKey: 'checklist',
        ),
      ],
    ),
    DailyAmalPresetPack(
      title: l10n.presetQuranStarter,
      description: l10n.presetQuranStarterDescription,
      items: [
        DailyAmalPresetItem(
          title: l10n.presetReadOnePageQuran,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
        ),
        DailyAmalPresetItem(
          title: l10n.presetReviewShortSurah,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
        ),
        DailyAmalPresetItem(
          title: l10n.presetListenQuranRecitation,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
        ),
      ],
    ),
  ];
}
