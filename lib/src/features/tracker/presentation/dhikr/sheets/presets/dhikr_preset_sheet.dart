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

Future<void> showDhikrPresetSheet({required BuildContext context}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => const DhikrPresetSheet(),
  );
}

class DhikrPresetSheet extends ConsumerStatefulWidget {
  const DhikrPresetSheet({super.key});

  @override
  ConsumerState<DhikrPresetSheet> createState() => _DhikrPresetSheetState();
}

class _DhikrPresetSheetState extends ConsumerState<DhikrPresetSheet> {
  bool _adding = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final packs = dhikrPresetPacks(l10n);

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
              onTap: () {
                if (_adding) return;
                _addPack(context, pack, l10n);
              },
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
    DhikrPresetPack pack,
    AppLocalizations l10n,
  ) async {
    setState(() => _adding = true);

    try {
      final repository = ref.read(trackerRepositoryProvider);
      final categories = await repository.getCategories(TrackerSection.dhikr);
      final existingItems = await repository.getItems(TrackerSection.dhikr);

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
        final itemId = await repository.createTrackerItem(
          section: TrackerSection.dhikr,
          categoryId: categoryId,
          title: presetItem.title,
          description: presetItem.description,
          trackerType: TrackerType.counter,
          targetValue: presetItem.targetValue,
          unit: 'count',
          iconKey: presetItem.iconKey,
          colorToken: 'dhikr',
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
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.authErrorUnknown)));
      }
    } finally {
      if (mounted) {
        setState(() => _adding = false);
      }
    }
  }
}

/// The dhikr page's preset packs (public for tests). Categories are the
/// built-in ones (Tasbih, Istighfar, Durood), as in onboarding.
List<DhikrPresetPack> dhikrPresetPacks(AppLocalizations l10n) {
  return [
    DhikrPresetPack(
      title: l10n.presetBeginnerDhikr,
      description: l10n.presetBeginnerDhikrDescription,
      items: [
        DhikrPresetItem(
          title: l10n.presetSubhanAllah,
          categoryName: 'Tasbih',
          targetValue: 33,
          iconKey: 'fingerprint',
          // Muslim 597: after every prayer.
          routineSlots: const [
            RoutineSlot.afterFajr,
            RoutineSlot.afterDhuhr,
            RoutineSlot.afterAsr,
            RoutineSlot.afterMaghrib,
            RoutineSlot.afterIsha,
          ],
        ),
        DhikrPresetItem(
          title: l10n.presetAlhamdulillah,
          categoryName: 'Tasbih',
          targetValue: 33,
          iconKey: 'favorite',
          routineSlots: const [
            RoutineSlot.afterFajr,
            RoutineSlot.afterDhuhr,
            RoutineSlot.afterAsr,
            RoutineSlot.afterMaghrib,
            RoutineSlot.afterIsha,
          ],
        ),
        DhikrPresetItem(
          title: l10n.presetAllahuAkbar,
          categoryName: 'Tasbih',
          targetValue: 34,
          iconKey: 'auto_awesome',
          routineSlots: const [
            RoutineSlot.afterFajr,
            RoutineSlot.afterDhuhr,
            RoutineSlot.afterAsr,
            RoutineSlot.afterMaghrib,
            RoutineSlot.afterIsha,
          ],
        ),
      ],
    ),
    DhikrPresetPack(
      title: l10n.presetMorningEveningDhikr,
      description: l10n.presetMorningEveningDhikrDescription,
      items: [
        DhikrPresetItem(
          title: l10n.presetAstaghfirullah,
          categoryName: 'Istighfar',
          targetValue: 100,
          iconKey: 'repeat',
        ),
        DhikrPresetItem(
          title: l10n.presetDuroodShareef,
          categoryName: 'Durood',
          targetValue: 100,
          iconKey: 'favorite',
        ),
      ],
    ),
    // Morning and evening (preset plan step 5, the user's list
    // 2026-11-19): after Fajr and after Maghrib. The name has the Arabic,
    // the description the pronunciation and meaning.
    DhikrPresetPack(
      title: l10n.presetSunnahDhikrPack,
      description: l10n.presetSunnahDhikrPackDescription,
      items: [
        DhikrPresetItem(
          title: l10n.presetAllahummaAjirni,
          description: l10n.presetAllahummaAjirniNote,
          categoryName: 'Istighfar',
          targetValue: 7,
          iconKey: 'repeat',
          // Abu Dawud 5079 (Al-Albani: weak).
          routineSlots: const [RoutineSlot.afterFajr, RoutineSlot.afterMaghrib],
        ),
        DhikrPresetItem(
          title: l10n.presetSayyidulIstighfar,
          description: l10n.presetSayyidulIstighfarNote,
          categoryName: 'Istighfar',
          targetValue: 1,
          iconKey: 'repeat',
          // Bukhari 6306: in the morning and in the evening.
          routineSlots: const [RoutineSlot.afterFajr, RoutineSlot.afterMaghrib],
        ),
        DhikrPresetItem(
          title: l10n.presetLaIlahaIllallahWahdahu,
          description: l10n.presetLaIlahaIllallahWahdahuNote,
          categoryName: 'Tasbih',
          targetValue: 10,
          iconKey: 'auto_awesome',
          routineSlots: const [RoutineSlot.afterFajr, RoutineSlot.afterMaghrib],
        ),
        DhikrPresetItem(
          title: l10n.presetSubhanAllahiWaBihamdihi,
          description: l10n.presetSubhanAllahiWaBihamdihiNote,
          categoryName: 'Tasbih',
          targetValue: 100,
          iconKey: 'fingerprint',
          // Bukhari 6405: a hundred times a day.
          routineSlots: const [RoutineSlot.afterFajr],
        ),
      ],
    ),
  ];
}
