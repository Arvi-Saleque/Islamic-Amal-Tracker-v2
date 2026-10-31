import 'package:flutter/material.dart';

import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../../routines/presentation/widgets/routine_helpers.dart';

/// "When will you do it": any time, or one routine time. Shown as chips so
/// the choice is in view (it also puts the amal in that routine time).
class DailyAmalRoutineSelector extends StatelessWidget {
  const DailyAmalRoutineSelector({
    required this.slot,
    required this.onChanged,
    super.key,
  });

  final RoutineSlot? slot;
  final ValueChanged<RoutineSlot?> onChanged;

  static const _order = [
    RoutineSlot.tahajjud,
    RoutineSlot.afterFajr,
    RoutineSlot.afterDhuhr,
    RoutineSlot.afterAsr,
    RoutineSlot.afterMaghrib,
    RoutineSlot.afterIsha,
    RoutineSlot.beforeSleep,
    RoutineSlot.friday,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.amal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.schedule_outlined,
              size: 18,
              color: tokens.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              l10n.amalWhenLabel,
              style: textTheme.labelLarge?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumSelectablePill(
              label: l10n.amalSunAnytime,
              selected: slot == null,
              accent: accent,
              filledWhenSelected: true,
              onTap: () => onChanged(null),
            ),
            for (final option in _order)
              PremiumSelectablePill(
                label: routineSlotLabel(l10n, option),
                selected: slot == option,
                accent: accent,
                filledWhenSelected: true,
                onTap: () => onChanged(option),
              ),
          ],
        ),
      ],
    );
  }
}
