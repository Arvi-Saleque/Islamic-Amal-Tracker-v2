import 'package:flutter/material.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'routine_helpers.dart';

class RoutineSlotChip extends StatelessWidget {
  const RoutineSlotChip({
    required this.slot,
    required this.accentColor,
    super.key,
  });

  final RoutineSlot slot;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 6,
        vertical: 2,
      ),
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
          Icon(
            routineSlotIcon(slot),
            size: 11,
            color: accentColor,
          ),
          const SizedBox(width: 4),
          Text(
            routineSlotLabel(l10n, slot),
            style: textTheme.bodySmall?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.bold,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}
