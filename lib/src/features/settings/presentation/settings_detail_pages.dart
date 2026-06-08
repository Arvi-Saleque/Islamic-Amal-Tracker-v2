import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/sync/application/phase6_manual_push_controller.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/appearance_settings_card.dart';
import 'widgets/cloud_sync_auth_card.dart';
import 'widgets/danger_zone_card.dart';
import 'widgets/debug_data_card.dart';
import 'widgets/force_repair_sync_card.dart';
import 'widgets/language_settings_card.dart';
import 'widgets/notification_settings_card.dart';
import 'widgets/prayer_settings_summary_card.dart';
import 'widgets/privacy_data_card.dart';
import 'widgets/settings_detail_scaffold.dart';
import 'widgets/time_picker_style_settings_card.dart';
import 'widgets/app_guide_settings_card.dart';

class AppGuidePage extends StatelessWidget {
  const AppGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsAppGuideTitle,
      subtitle: l10n.settingsAppGuideSubtitle,
      icon: Icons.help_outline_rounded,
      accent: tokens.primaryAccent,
      children: const [AppGuideSettingsCard()],
    );
  }
}

class CloudBackupSyncPage extends ConsumerWidget {
  const CloudBackupSyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'Cloud Backup & Sync',
      subtitle: 'Sign in, backup, restore, and sync your tracker data.',
      icon: Icons.cloud_sync_rounded,
      accent: tokens.primaryAccent,
      onRefresh: () async {
        await ref
            .read(phase6ManualPushControllerProvider.notifier)
            .refreshDiagnostics();
        await ref.read(appSyncServiceProvider).requestSync();
      },
      children: const [
        CloudSyncAuthCard(),
        SizedBox(height: AppSpacing.md),
        ForceRepairSyncCard(),
        SizedBox(height: AppSpacing.md),
        DebugDataCard(),
      ],
    );
  }
}

class ThemeAppearancePage extends StatelessWidget {
  const ThemeAppearancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'Theme & Appearance',
      subtitle: 'Choose your app theme and visual style.',
      icon: Icons.palette_rounded,
      accent: tokens.settingsAccent,
      children: const [AppearanceSettingsCard()],
    );
  }
}

class TimeSelectionStylePage extends StatelessWidget {
  const TimeSelectionStylePage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'Time Selection Style',
      subtitle: 'Choose analog or digital time picker style.',
      icon: Icons.schedule_rounded,
      accent: tokens.primaryAccent,
      children: const [TimePickerStyleSettingsCard()],
    );
  }
}

class LanguageSettingsPage extends StatelessWidget {
  const LanguageSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'Language',
      subtitle: 'Select app language and text preference.',
      icon: Icons.translate_rounded,
      accent: tokens.duaAccent,
      children: const [LanguageSettingsCard()],
    );
  }
}

class PrayerTimeSettingsPage extends StatelessWidget {
  const PrayerTimeSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'Prayer Time Settings',
      subtitle: 'Manage location and prayer calculation settings.',
      icon: Icons.mosque_rounded,
      accent: tokens.prayerAccent,
      children: const [PrayerSettingsSummaryCard()],
    );
  }
}

class RemindersSettingsPage extends StatelessWidget {
  const RemindersSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'Reminders',
      subtitle: 'Manage notifications and alarm reliability.',
      icon: Icons.notifications_active_rounded,
      accent: tokens.warningColor,
      children: const [NotificationSettingsCard()],
    );
  }
}

class PrivacyDataPage extends StatelessWidget {
  const PrivacyDataPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'Privacy & Data',
      subtitle: 'Review local-first storage and privacy information.',
      icon: Icons.lock_rounded,
      accent: tokens.successColor,
      children: const [
        PrivacyDataCard(),
        SizedBox(height: AppSpacing.md),
        DangerZoneCard(),
      ],
    );
  }
}

class ProfileDetailPage extends ConsumerWidget {
  const ProfileDetailPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final authState = ref.watch(authNotifierProvider);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    // Pop the page automatically if logged out
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (next is! AuthAuthenticated) {
        Navigator.of(context).maybePop();
      }
    });

    if (authState is! AuthAuthenticated) {
      return SettingsDetailScaffold(
        title: 'Profile',
        subtitle: 'Manage your profile details and sync account.',
        icon: Icons.account_circle_rounded,
        accent: tokens.primaryAccent,
        children: [
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.account_circle_outlined,
                  size: 64,
                  color: tokens.textSecondary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Not Signed In',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Sign in to synchronize your prayer times, daily habits, reading logs, and reflection journal with the cloud.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PremiumPillButton(
                  label: 'Sign In / Sign Up',
                  onPressed: () {
                    // Navigate to sign in route
                    Navigator.of(context).pop();
                    GoRouter.of(context).push('/auth/signin');
                  },
                ),
              ],
            ),
          ),
        ],
      );
    }

    final user = authState.user;
    final initial = (user.displayName ?? user.email).isNotEmpty
        ? (user.displayName ?? user.email)[0].toUpperCase()
        : 'U';

    return SettingsDetailScaffold(
      title: 'Profile',
      subtitle: 'Manage your profile details and sync account.',
      icon: Icons.account_circle_rounded,
      accent: tokens.primaryAccent,
      children: [
        PremiumCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              // Avatar
              CircleAvatar(
                radius: 40,
                backgroundColor: tokens.primaryAccent.withValues(alpha: 0.1),
                child: Text(
                  initial,
                  style: textTheme.headlineMedium?.copyWith(
                    color: tokens.primaryAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Profile info list
              _buildProfileRow(
                context,
                icon: Icons.person_rounded,
                label: 'Name',
                value: user.displayName ?? 'Not set',
              ),
              const Divider(height: AppSpacing.lg),
              _buildProfileRow(
                context,
                icon: Icons.email_rounded,
                label: 'Email',
                value: user.email,
              ),

              const Divider(height: AppSpacing.lg),
              _buildProfileRow(
                context,
                icon: Icons.cloud_done_rounded,
                label: 'Sync Status',
                value: _getSyncStatusString(authState.restoreStatus),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Log Out Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    ref.read(authNotifierProvider.notifier).signOut();
                  },
                  icon: Icon(Icons.logout_rounded, color: colorScheme.error),
                  label: Text(
                    'Log Out',
                    style: TextStyle(
                      color: colorScheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    side: BorderSide(
                      color: colorScheme.error.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getSyncStatusString(AuthRestoreStatus status) {
    return switch (status) {
      AuthRestoreStatus.restoring => 'Restoring cloud backup',
      AuthRestoreStatus.bootstrapRestored => 'Restore complete',
      AuthRestoreStatus.normalPullComplete => 'Connected & Synced',
      AuthRestoreStatus.pendingOffline => 'Pending offline restore',
      AuthRestoreStatus.failed => 'Restore failed',
      AuthRestoreStatus.blocked => 'Restore blocked',
      AuthRestoreStatus.idle => 'Connected & Synced',
    };
  }

  Widget _buildProfileRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: tokens.primaryAccent, size: 20),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
