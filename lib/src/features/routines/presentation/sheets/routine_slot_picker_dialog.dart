import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../routine_times/presentation/more_routine_times.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../models/routine_slot_pick_result.dart';

/// "When": no routine time, or any number of routine times (built-in or
/// the user's own), [currentKeys] picked to start with (2026-11-18: a dua
/// may be in several times; picking one used to move it out of the
/// others). Returns null when cancelled. Keys the dialog does not list
/// (a time that is gone) are kept.
Future<RoutineSlotPickResult?> showRoutineSlotPickerDialog({
  required BuildContext context,
  List<RoutineTimeKey> currentKeys = const [],
}) {
  return showDialog<RoutineSlotPickResult>(
    context: context,
    builder: (ctx) => _RoutineSlotPickerDialog(currentKeys: currentKeys),
  );
}

class _RoutineSlotPickerDialog extends ConsumerStatefulWidget {
  const _RoutineSlotPickerDialog({required this.currentKeys});

  final List<RoutineTimeKey> currentKeys;

  @override
  ConsumerState<_RoutineSlotPickerDialog> createState() =>
      _RoutineSlotPickerDialogState();
}

class _RoutineSlotPickerDialogState
    extends ConsumerState<_RoutineSlotPickerDialog> {
  late final Set<RoutineTimeKey> _selected;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.currentKeys};
  }

  void _toggle(RoutineTimeKey key) => setState(() {
    if (!_selected.remove(key)) _selected.add(key);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final options = routineTimeOptions(
      l10n,
      ref.watch(routineTimesForPickersProvider),
    );
    final own = [
      for (final option in options)
        if (option.own) option,
    ];
    Widget tile(RoutineTimeOption option) => _SlotSelectionTile(
      label: option.label,
      icon: option.icon,
      selected: _selected.contains(option.key),
      accent: tokens.primaryAccent,
      onTap: () => _toggle(option.key),
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.bottomSheetBackground,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.assignToRoutine,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.routinePickTimesHint,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _SlotSelectionTile(
                      label: l10n.routineSlotNone,
                      icon: Icons.block_rounded,
                      selected: _selected.isEmpty,
                      accent: tokens.primaryAccent,
                      onTap: () => setState(_selected.clear),
                    ),
                    for (final option in options)
                      if (!option.own) ...[
                        const SizedBox(height: AppSpacing.sm),
                        tile(option),
                      ],
                    const SizedBox(height: AppSpacing.sm),
                    MoreRoutineTimes(
                      count: own.length,
                      anyPicked: own.any(
                        (option) => _selected.contains(option.key),
                      ),
                      builder: (context) => Column(
                        children: [
                          for (final option in own) ...[
                            tile(option),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(tokens.pillRadius),
                      ),
                    ),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      // The item's own order first, new times after in
                      // the list's order; unlisted keys stay.
                      final listed = {for (final o in options) o.key};
                      final keys = <RoutineTimeKey>[
                        for (final key in widget.currentKeys)
                          if (_selected.contains(key) || !listed.contains(key))
                            key,
                        for (final option in options)
                          if (_selected.contains(option.key) &&
                              !widget.currentKeys.contains(option.key))
                            option.key,
                      ];
                      Navigator.of(context).pop(RoutineSlotPickResult(keys));
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(tokens.pillRadius),
                      ),
                      backgroundColor: tokens.primaryAccent,
                      foregroundColor: colorScheme.onPrimary,
                    ),
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotSelectionTile extends StatelessWidget {
  const _SlotSelectionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.06)
                : tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: selected ? accent : tokens.borderColor,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              PremiumRoundIconBadge(
                icon: icon,
                accent: selected ? accent : tokens.textMuted,
                size: 34,
                iconSize: 16,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: selected
                        ? colorScheme.onSurface
                        : tokens.textSecondary,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w700,
                  ),
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: accent, size: 22)
              else
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  color: tokens.borderColor,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
