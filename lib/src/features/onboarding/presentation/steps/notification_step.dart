import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../widgets/onboarding_choice_card.dart';
import '../widgets/onboarding_permission_card.dart';

class NotificationStep extends StatelessWidget {
  const NotificationStep({
    required this.notificationsEnabled,
    required this.onChanged,
    super.key,
  });

  final bool notificationsEnabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return ListView(
      children: [
        OnboardingPermissionCard(
          title: l10n.onboardingNotificationsTitle,
          description: l10n.onboardingNotificationsDescription,
          accent: tokens.warningColor,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.notifications_active_outlined,
          title: l10n.onboardingEnableNotifications,
          description: l10n.onboardingEnableNotificationsDescription,
          selected: notificationsEnabled,
          onTap: () => onChanged(true),
          accent: tokens.warningColor,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.notifications_off_outlined,
          title: l10n.onboardingSkipNotifications,
          description: l10n.onboardingSkipNotificationsDescription,
          selected: !notificationsEnabled,
          onTap: () => onChanged(false),
          accent: tokens.textMuted,
        ),
      ],
    );
  }
}
