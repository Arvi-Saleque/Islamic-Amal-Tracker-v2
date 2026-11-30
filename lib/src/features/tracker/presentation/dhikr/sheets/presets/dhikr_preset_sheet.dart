import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../routine_times/data/routine_amal_set.dart';
import '../../../widgets/preset_pick_sheet.dart';
import '../../models/dhikr_preset_item.dart';
import '../../models/dhikr_preset_pack.dart';

import '../../utils/dhikr_l10n_helper.dart';
import 'dhikr_preset_pack_card.dart';
import '../../../../../../shared/widgets/layout/app_bottom_sheet.dart';

Future<void> showDhikrPresetSheet({required BuildContext context}) {
  return showAppBottomSheet<void>(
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

  /// The pack's items to pick, each with where it stands (the same sheet
  /// as the Amal and Reading pages). Picked items are added, or get their
  /// missing routine times; nothing is made twice.
  Future<void> _addPack(
    BuildContext context,
    DhikrPresetPack pack,
    AppLocalizations l10n,
  ) async {
    setState(() => _adding = true);
    try {
      final service = ref.read(routineAmalSetServiceProvider);
      final set = [
        for (final item in pack.items)
          RoutineAmalItem(
            key: DhikrL10nHelper.canonicalItemTitleKey(item.title),
            section: TrackerSection.dhikr,
            title: item.title,
            description: item.description,
            categoryName: item.categoryName,
            categoryCreateName: item.categoryName,
            iconKey: item.iconKey,
            slots: item.routineSlots,
            targetValue: item.targetValue,
            unit: 'count',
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
              subtitle: DhikrL10nHelper.localizeCategoryNameWithL10n(
                l10n,
                amal.categoryName,
              ),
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
