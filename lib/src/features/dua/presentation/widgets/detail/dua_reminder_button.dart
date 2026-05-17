import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class DuaReminderButton extends StatelessWidget {
  const DuaReminderButton({
    required this.reminderEnabled,
    required this.onPressed,
    super.key,
  });

  final bool reminderEnabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return IconButton(
      tooltip: l10n.reminder,
      onPressed: onPressed,
      icon: Icon(
        reminderEnabled
            ? Icons.notifications_active_rounded
            : Icons.notifications_none_rounded,
        color: tokens.dua,
      ),
    );
  }
}
