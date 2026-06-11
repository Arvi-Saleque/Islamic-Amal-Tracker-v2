import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../widgets/onboarding_choice_card.dart';

class NotificationStep extends ConsumerStatefulWidget {
  const NotificationStep({
    required this.notificationsEnabled,
    required this.notificationPermissionRequested,
    required this.notificationPermissionGranted,
    required this.onEnable,
    required this.onSkip,
    super.key,
  });

  final bool notificationsEnabled;
  final bool notificationPermissionRequested;
  final bool notificationPermissionGranted;
  final Future<void> Function() onEnable;
  final VoidCallback onSkip;

  @override
  ConsumerState<NotificationStep> createState() => _NotificationStepState();
}

class _NotificationStepState extends ConsumerState<NotificationStep> {
  var _requesting = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final prayerSettings = ref.watch(prayerTimeSettingsProvider);
    final hasLocation =
        prayerSettings.whenOrNull(data: (value) => value.hasLocation) ?? false;

    return ListView(
      children: [
        Text(
          l10n.onboardingNotificationsSetupTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.onboardingNotificationsSetupSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _NotificationInfoCard(
          icon: Icons.info_outline,
          message: l10n.onboardingNotificationsOptionalInfo,
          accent: tokens.infoColor,
        ),
        if (widget.notificationsEnabled && !hasLocation) ...[
          const SizedBox(height: AppSpacing.md),
          _NotificationInfoCard(
            icon: Icons.schedule_outlined,
            message: l10n.onboardingPrayerRemindersNeedLocation,
            accent: tokens.warningColor,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        OnboardingChoiceCard(
          icon: Icons.notifications_active_outlined,
          title: l10n.onboardingEnableReminders,
          description: l10n.onboardingEnableRemindersDescription,
          selected: widget.notificationsEnabled,
          onTap: _requesting ? () {} : _enable,
          accent: tokens.warningColor,
        ),
        if (_requesting) ...[
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(color: tokens.warningColor),
        ],
        if (widget.notificationPermissionRequested &&
            !widget.notificationPermissionGranted) ...[
          const SizedBox(height: AppSpacing.md),
          _NotificationInfoCard(
            icon: Icons.notifications_off_outlined,
            message: l10n.onboardingNotificationPermissionDenied,
            accent: tokens.textMuted,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.notifications_off_outlined,
          title: l10n.onboardingNotNow,
          description: l10n.onboardingNotNowDescription,
          selected: !widget.notificationsEnabled,
          onTap: widget.onSkip,
          accent: tokens.textMuted,
        ),
      ],
    );
  }

  Future<void> _enable() async {
    setState(() => _requesting = true);
    try {
      await widget.onEnable();
    } finally {
      if (mounted) {
        setState(() => _requesting = false);
      }
    }
  }
}

class _NotificationInfoCard extends StatelessWidget {
  const _NotificationInfoCard({
    required this.icon,
    required this.message,
    required this.accent,
  });

  final IconData icon;
  final String message;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: EdgeInsets.all(tokens.cardPadding),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withValues(alpha: 0.08),
          tokens.cardBackground,
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: Color.alphaBlend(
            accent.withValues(alpha: 0.20),
            tokens.borderColor,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: AppIconSizes.md),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: tokens.textPrimary,
                height: AppLineHeights.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
