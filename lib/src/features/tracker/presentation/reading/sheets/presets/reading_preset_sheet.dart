import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../routine_times/data/routine_amal_set.dart';
import '../../../widgets/preset_pick_sheet.dart';
import '../../models/reading_preset_item.dart';
import '../../models/reading_preset_pack.dart';
import '../../utils/reading_l10n_helper.dart';
import 'reading_preset_pack_card.dart';
import '../../../../../../shared/widgets/layout/app_bottom_sheet.dart';

Future<void> showReadingPresetSheet({
  required BuildContext context,
  required List<TrackerCategory> categories,
  required List<TrackerItem> existingItems,
}) {
  return showAppBottomSheet<void>(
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

  /// The pack's items to pick, each with where it stands (the same sheet
  /// as the Amal and Dhikr pages); nothing is made twice.
  Future<void> _addPack(
    BuildContext context,
    WidgetRef ref,
    ReadingPresetPack pack,
    AppLocalizations l10n,
  ) async {
    final service = ref.read(routineAmalSetServiceProvider);
    final set = [
      for (final item in pack.items)
        RoutineAmalItem(
          key: ReadingL10nHelper.canonicalItemTitleKey(item.title),
          section: TrackerSection.reading,
          title: item.title,
          categoryName: item.categoryName,
          categoryCreateName: item.categoryName,
          iconKey: 'menu_book',
          slots: item.routineSlots,
          targetValue: item.targetValue,
          unit: item.unit,
        ),
    ];
    final states = await service.states(set);
    if (!context.mounted) return;
    var added = false;
    await showPresetPickSheet(
      context: context,
      title: pack.title,
      rows: [
        for (final amal in set)
          PresetPickRow(
            title: amal.title,
            subtitle: amal.categoryName,
            iconKey: amal.iconKey,
            state: states[amal.key]?.$1 ?? RoutineAmalState.missing,
          ),
      ],
      onApply: (picked) async {
        await service.apply([for (final i in picked) set[i]]);
        added = true;
      },
    );
    if (added && context.mounted) {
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
