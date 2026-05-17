import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';

class ReminderDeleteButton extends StatelessWidget {
  const ReminderDeleteButton({
    required this.saving,
    required this.onPressed,
    super.key,
  });

  final bool saving;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: saving ? null : onPressed,
        icon: const Icon(Icons.notifications_off_outlined),
        label: Text(l10n.removeReminder),
      ),
    );
  }
}
