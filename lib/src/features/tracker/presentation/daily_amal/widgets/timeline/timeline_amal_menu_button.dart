import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/platform/app_platform.dart';
import '../../models/daily_amal_item_action.dart';

class TimelineAmalMenuButton extends StatelessWidget {
  const TimelineAmalMenuButton({
    required this.onEdit,
    required this.onReminder,
    required this.onAssignToRoutine,
    required this.onRemove,
    super.key,
  });

  final VoidCallback? onEdit;
  final VoidCallback? onReminder;
  final VoidCallback? onAssignToRoutine;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<DailyAmalItemAction>(
      tooltip: '',
      icon: Icon(
        Icons.chevron_right_rounded,
        color: colorScheme.onSurfaceVariant,
      ),
      onSelected: (action) {
        switch (action) {
          case DailyAmalItemAction.edit:
            onEdit?.call();
          case DailyAmalItemAction.reminder:
            onReminder?.call();
          case DailyAmalItemAction.assignToRoutine:
            onAssignToRoutine?.call();
          case DailyAmalItemAction.remove:
            onRemove?.call();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: DailyAmalItemAction.edit, child: Text(l10n.edit)),
        if (hasDeviceReminders)
          PopupMenuItem(
            value: DailyAmalItemAction.reminder,
            child: Text(l10n.reminder),
          ),
        PopupMenuItem(
          value: DailyAmalItemAction.assignToRoutine,
          child: Text(l10n.assignToRoutine),
        ),
        PopupMenuItem(
          value: DailyAmalItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}
