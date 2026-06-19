import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class ReminderTimePickerTile extends StatelessWidget {
  const ReminderTimePickerTile({
    required this.selectedTime,
    required this.accentColor,
    required this.onPickTime,
    super.key,
  });

  final TimeOfDay selectedTime;
  final Color accentColor;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      onTap: onPickTime,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.schedule_rounded, color: accentColor),
        title: Text(l10n.reminderTime),
        subtitle: Text(
          AppTimeFormatter.formatTimeOfDay(
            selectedTime,
            Localizations.localeOf(context).languageCode,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: tokens.textSecondary,
        ),
      ),
    );
  }
}
