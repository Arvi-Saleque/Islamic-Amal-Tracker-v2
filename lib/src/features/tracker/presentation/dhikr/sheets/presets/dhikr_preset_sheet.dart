import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/tracker_repository.dart';
import '../../models/dhikr_preset_item.dart';
import '../../models/dhikr_preset_pack.dart';
import '../../utils/dhikr_l10n_helper.dart';
import 'dhikr_preset_pack_card.dart';

Future<void> showDhikrPresetSheet({
  required BuildContext context,
  required List<TrackerCategory> categories,
  required List<TrackerItem> existingItems,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) =>
        DhikrPresetSheet(categories: categories, existingItems: existingItems),
  );
}

class DhikrPresetSheet extends ConsumerWidget {
  const DhikrPresetSheet({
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
            DhikrPresetPackCard(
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
    DhikrPresetPack pack,
    AppLocalizations l10n,
  ) async {
    final repository = ref.read(trackerRepositoryProvider);

    // Build a map of existing categories by canonical key to avoid duplicates
    final existingCategoriesByCanonical = {
      for (final cat in categories)
        DhikrL10nHelper.canonicalCategoryKey(cat.name): cat.id,
    };

    // Track existing items by their canonical title key to prevent duplicates
    final existingTitleKeys = existingItems
        .map((e) => DhikrL10nHelper.canonicalItemTitleKey(e.title))
        .toSet();

    // To track categories created during this batch
    final categoryIdsByKey = <String, String>{};

    for (final presetItem in pack.items) {
      final presetItemKey = DhikrL10nHelper.canonicalItemTitleKey(
        presetItem.title,
      );

      // Skip if this item title already exists
      if (existingTitleKeys.contains(presetItemKey)) {
        continue;
      }

      final presetCategoryKey = DhikrL10nHelper.canonicalCategoryKey(
        presetItem.categoryName,
      );
      String? categoryId =
          existingCategoriesByCanonical[presetCategoryKey] ??
          categoryIdsByKey[presetCategoryKey];

      // Create the category if it doesn't exist
      if (categoryId == null) {
        categoryId = await repository.createCategory(
          section: TrackerSection.dhikr,
          name: presetItem.categoryName,
          iconKey: 'favorite', // Default category icon for dhikr
          colorToken: 'dhikr',
        );
        categoryIdsByKey[presetCategoryKey] = categoryId;
      }

      // Create the Dhikr item
      await repository.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: categoryId,
        title: presetItem.title,
        trackerType: TrackerType.counter,
        targetValue: presetItem.targetValue,
        unit: 'count',
        iconKey: presetItem.iconKey,
        colorToken: 'dhikr',
      );
      existingTitleKeys.add(presetItemKey);
    }

    if (context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.presetAdded)));
    }
  }
}

List<DhikrPresetPack> _presetPacks(AppLocalizations l10n) {
  return [
    DhikrPresetPack(
      title: l10n.presetBeginnerDhikr,
      description: l10n.presetBeginnerDhikrDescription,
      items: [
        DhikrPresetItem(
          title: l10n.presetSubhanAllah,
          categoryName: l10n.presetCategoryPraise,
          targetValue: 33,
          iconKey: 'fingerprint',
        ),
        DhikrPresetItem(
          title: l10n.presetAlhamdulillah,
          categoryName: l10n.presetCategoryPraise,
          targetValue: 33,
          iconKey: 'favorite',
        ),
        DhikrPresetItem(
          title: l10n.presetAllahuAkbar,
          categoryName: l10n.presetCategoryPraise,
          targetValue: 34,
          iconKey: 'auto_awesome',
        ),
      ],
    ),
    DhikrPresetPack(
      title: l10n.presetMorningEveningDhikr,
      description: l10n.presetMorningEveningDhikrDescription,
      items: [
        DhikrPresetItem(
          title: l10n.presetAstaghfirullah,
          categoryName: l10n.presetCategorySeekingForgiveness,
          targetValue: 100,
          iconKey: 'repeat',
        ),
        DhikrPresetItem(
          title: l10n.presetDuroodShareef,
          categoryName: l10n.presetCategoryPraise,
          targetValue: 100,
          iconKey: 'favorite',
        ),
      ],
    ),
  ];
}
