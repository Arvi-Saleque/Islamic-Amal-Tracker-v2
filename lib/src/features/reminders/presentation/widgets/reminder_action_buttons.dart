import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'reminder_delete_button.dart';

class ReminderActionButtons extends StatelessWidget {
  const ReminderActionButtons({
    required this.saving,
    required this.hasEnabledReminder,
    required this.onSave,
    required this.onDelete,
    super.key,
  });

  final bool saving;
  final bool hasEnabledReminder;
  final VoidCallback onSave;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasEnabledReminder) ...[
            ReminderDeleteButton(saving: saving, onPressed: onDelete),
            const SizedBox(height: AppSpacing.sm),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: saving ? null : Navigator.of(context).pop,
                  child: Text(l10n.cancel),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  onPressed: saving ? null : onSave,
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(l10n.save),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
