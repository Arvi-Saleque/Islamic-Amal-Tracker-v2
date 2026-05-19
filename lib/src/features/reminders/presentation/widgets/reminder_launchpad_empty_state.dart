import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class ReminderLaunchpadEmptyState extends StatelessWidget {
  const ReminderLaunchpadEmptyState({
    required this.onCreatePressed,
    required this.onBrowsePresetsPressed,
    super.key,
  });

  final VoidCallback onCreatePressed;
  final VoidCallback onBrowsePresetsPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          // Beautiful Illustration using Flutter Icons
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: tokens.settingsAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: IgnorePointer(
              ignoring: true,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.notifications_outlined,
                    size: 64,
                    color: tokens.settingsAccent.withValues(alpha: 0.5),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(
                      Icons.star_rounded,
                      size: 24,
                      color: tokens.primaryAccent,
                    ),
                  ),
                  Positioned(
                    left: 4,
                    bottom: 4,
                    child: Icon(
                      Icons.nights_stay_rounded,
                      size: 20,
                      color: tokens.prayer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.noRemindersYet,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.noRemindersDescription,
            style: TextStyle(color: tokens.textSecondary, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          PremiumPillButton(
            label: l10n.newReminder,
            leadingIcon: Icons.add_rounded,
            accentColor: tokens.settingsAccent,
            onPressed: onCreatePressed,
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: onBrowsePresetsPressed,
            child: Text(
              l10n.quickPresets, // "Browse Presets" fallback
              style: TextStyle(
                color: tokens.settingsAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
