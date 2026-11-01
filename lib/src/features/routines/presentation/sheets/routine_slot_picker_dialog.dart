import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../models/routine_slot_pick_result.dart';

/// "When": no routine time, or one routine time (built-in or the user's
/// own). Returns null when cancelled.
Future<RoutineSlotPickResult?> showRoutineSlotPickerDialog({
  required BuildContext context,
  RoutineTimeKey? currentSlot,
}) {
  return showDialog<RoutineSlotPickResult>(
    context: context,
    builder: (ctx) => _RoutineSlotPickerDialog(currentSlot: currentSlot),
  );
}

class _RoutineSlotPickerDialog extends ConsumerStatefulWidget {
  const _RoutineSlotPickerDialog({this.currentSlot});

  final RoutineTimeKey? currentSlot;

  @override
  ConsumerState<_RoutineSlotPickerDialog> createState() =>
      _RoutineSlotPickerDialogState();
}

class _RoutineSlotPickerDialogState
    extends ConsumerState<_RoutineSlotPickerDialog> {
  RoutineTimeKey? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentSlot;
  }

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
              l10n.assignRoutineSlotHint,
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
                      selected: _selected == null,
                      accent: tokens.primaryAccent,
                      onTap: () => setState(() => _selected = null),
                    ),
                    for (final option in options) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _SlotSelectionTile(
                        label: option.label,
                        icon: option.icon,
                        selected: _selected == option.key,
                        accent: tokens.primaryAccent,
                        onTap: () => setState(() => _selected = option.key),
                      ),
                    ],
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
                      Navigator.of(
                        context,
                      ).pop(RoutineSlotPickResult(_selected));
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
