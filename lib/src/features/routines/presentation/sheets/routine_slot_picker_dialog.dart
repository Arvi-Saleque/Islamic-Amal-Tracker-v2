import 'package:flutter/material.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../models/routine_slot_pick_result.dart';
import '../widgets/routine_helpers.dart';

Future<RoutineSlotPickResult?> showRoutineSlotPickerDialog({
  required BuildContext context,
  RoutineSlot? currentSlot,
}) {
  return showDialog<RoutineSlotPickResult>(
    context: context,
    builder: (ctx) => _RoutineSlotPickerDialog(currentSlot: currentSlot),
  );
}

class _RoutineSlotPickerDialog extends StatefulWidget {
  const _RoutineSlotPickerDialog({this.currentSlot});

  final RoutineSlot? currentSlot;

  @override
  State<_RoutineSlotPickerDialog> createState() =>
      _RoutineSlotPickerDialogState();
}

class _RoutineSlotPickerDialogState extends State<_RoutineSlotPickerDialog> {
  RoutineSlot? _selected;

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
                fontWeight: FontWeight.w900,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PremiumCategoryChip(
                  label: l10n.routineSlotNone,
                  icon: Icons.block_rounded,
                  selected: _selected == null,
                  accent: colorScheme.onSurfaceVariant,
                  onSelected: (_) => setState(() => _selected = null),
                ),
                for (final slot in RoutineSlot.values)
                  PremiumCategoryChip(
                    label: routineSlotLabel(l10n, slot),
                    icon: routineSlotIcon(slot),
                    selected: _selected == slot,
                    accent: tokens.amal,
                    onSelected: (_) => setState(() => _selected = slot),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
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
