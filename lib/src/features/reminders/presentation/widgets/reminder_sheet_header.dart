import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'reminder_target_summary.dart';

class ReminderSheetHeader extends StatelessWidget {
  const ReminderSheetHeader({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.hasEnabledReminder,
    super.key,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final bool hasEnabledReminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        PremiumRoundIconBadge(icon: icon, accent: accentColor),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hasEnabledReminder ? l10n.editReminder : l10n.addReminder,
                style: textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              ReminderTargetSummary(title: title),
            ],
          ),
        ),
      ],
    );
  }
}
