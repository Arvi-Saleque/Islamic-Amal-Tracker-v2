import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../routine_times/routine_times_providers.dart';

/// A small chip naming the routine time [time] (built-in or own). Nothing
/// is shown for a key that matches no time.
class RoutineSlotChip extends ConsumerWidget {
  const RoutineSlotChip({
    required this.time,
    required this.accentColor,
    super.key,
  });

  final RoutineTimeKey time;
  final Color accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final option = routineTimeOptions(
      l10n,
      ref.watch(routineTimesForPickersProvider),
    ).where((option) => option.key == time).firstOrNull;
    if (option == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(option.icon, size: 11, color: accentColor),
          const SizedBox(width: 4),
          Text(
            option.label,
            style: textTheme.bodySmall?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
