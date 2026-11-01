import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/routine_time_key.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../../routine_times/routine_times_providers.dart';

/// "When will you do it": any time, or one routine time (built-in or the
/// user's own). Shown as chips so the choice is in view (it also puts the
/// amal in that routine time).
class DailyAmalRoutineSelector extends ConsumerWidget {
  const DailyAmalRoutineSelector({
    required this.slot,
    required this.onChanged,
    super.key,
  });

  final RoutineTimeKey? slot;
  final ValueChanged<RoutineTimeKey?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.amal;
    final options = routineTimeOptions(
      l10n,
      ref.watch(routineTimesForPickersProvider),
    );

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
            for (final option in options)
              PremiumSelectablePill(
                label: option.label,
                selected: slot == option.key,
                accent: accent,
                filledWhenSelected: true,
                onTap: () => onChanged(option.key),
              ),
          ],
        ),
      ],
    );
  }
}
