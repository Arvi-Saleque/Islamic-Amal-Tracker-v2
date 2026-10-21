import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'widgets/settings_action_tile.dart';
import 'widgets/settings_section_card.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/sync/application/phase6_manual_push_controller.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/appearance_settings_card.dart';
import 'widgets/arabic_font_settings_card.dart';
import 'widgets/cloud_sync_auth_card.dart';
import 'widgets/debug_data_card.dart';
import 'widgets/force_repair_sync_card.dart';
import 'widgets/language_settings_card.dart';
import 'widgets/notification_settings_card.dart';
import 'widgets/full_screen_reminder_settings_card.dart';
import 'widgets/dhikr_interval_settings_card.dart';
import 'widgets/prayer_settings_summary_card.dart';
import 'widgets/privacy_data_card.dart';
import 'widgets/settings_detail_scaffold.dart';
import 'widgets/time_picker_style_settings_card.dart';

class CloudBackupSyncPage extends ConsumerWidget {
  const CloudBackupSyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsCloudSyncTitle,
      subtitle: l10n.settingsCloudSyncSubtitle,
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

class AppearanceAndLanguagePage extends StatelessWidget {
  const AppearanceAndLanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsTileAppearanceLanguage,
      subtitle: l10n.settingsTileAppearanceLanguageSubtitle,
      icon: Icons.palette_rounded,
      accent: tokens.settingsAccent,
      children: const [
        AppearanceSettingsCard(),
        SizedBox(height: AppSpacing.md),
        LanguageSettingsCard(),
        SizedBox(height: AppSpacing.md),
        TimePickerStyleSettingsCard(),
      ],
    );
  }
}

class TextReadingSettingsPage extends StatelessWidget {
  const TextReadingSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsTileTextReading,
      subtitle: l10n.settingsTileTextReadingSubtitle,
      icon: Icons.text_fields_rounded,
      accent: tokens.duaAccent,
      children: const [ArabicFontSettingsCard()],
    );
  }
}

class PrayerTimeSettingsPage extends StatelessWidget {
  const PrayerTimeSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsTilePrayerCalendar,
      subtitle: l10n.settingsTilePrayerCalendarSubtitle,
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
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsRemindersTitle,
      subtitle: l10n.settingsRemindersSubtitle,
      icon: Icons.notifications_active_rounded,
      accent: tokens.warningColor,
      children: const [
        NotificationSettingsCard(),
        SizedBox(height: AppSpacing.lg),
        FullScreenReminderSettingsCard(),
        SizedBox(height: AppSpacing.lg),
        DhikrIntervalSettingsCard(),
      ],
    );
  }
}

class PrivacyDataPage extends StatelessWidget {
  const PrivacyDataPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsGroupPrivacyData,
      subtitle: l10n.settingsPrivacySubtitle,
      icon: Icons.lock_rounded,
      accent: tokens.successColor,
      children: const [PrivacyDataCard()],
    );
  }
}

class ProfileDetailPage extends ConsumerWidget {
  const ProfileDetailPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authNotifierProvider);
    final autoSyncHealth = ref.watch(autoSyncHealthProvider);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    // Pop the page automatically if logged out
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (next is AuthUnauthenticated) {
        Navigator.of(context).maybePop();
      }
    });

    if (authState is! AuthAuthenticated) {
      return SettingsDetailScaffold(
        title: l10n.settingsProfileTitle,
        subtitle: l10n.settingsDetailProfileSubtitle,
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
                  l10n.settingsDetailProfileNotSignedIn,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.settingsDetailProfileSyncInfo,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PremiumPillButton(
                  label: l10n.settingsDetailProfileSignInBtn,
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
      title: l10n.settingsProfileTitle,
      subtitle: l10n.settingsDetailProfileSubtitle,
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
                label: l10n.settingsDetailProfileName,
                value: user.displayName ?? l10n.settingsDetailProfileNameNotSet,
              ),
              const Divider(height: AppSpacing.lg),
              _buildProfileRow(
                context,
                icon: Icons.email_rounded,
                label: l10n.settingsDetailProfileEmail,
                value: user.email,
              ),

              const Divider(height: AppSpacing.lg),
              _buildProfileRow(
                context,
                icon: Icons.cloud_done_rounded,
                label: l10n.settingsDetailProfileSyncStatus,
                value:
                    autoSyncHealth.status == AutoSyncHealthStatus.failed &&
                        (authState.restoreStatus == AuthRestoreStatus.idle ||
                            authState.restoreStatus ==
                                AuthRestoreStatus.bootstrapRestored ||
                            authState.restoreStatus ==
                                AuthRestoreStatus.normalPullComplete)
                    ? l10n.cloudStatusSyncFailed
                    : _getSyncStatusString(authState.restoreStatus, l10n),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Log Out Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final result = await ref
                        .read(authNotifierProvider.notifier)
                        .signOut();
                    if (!context.mounted || result == SignOutResult.signedOut) {
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(result == SignOutResult.pendingChanges
                            ? "Some changes haven't synced yet."
                            : 'Sign out could not finish. Please retry.'),
                        action: result == SignOutResult.pendingChanges
                            ? SnackBarAction(
                                label: 'Sync now',
                                onPressed: () => ref
                                    .read(appSyncServiceProvider)
                                    .requestSync(),
                              )
                            : null,
                      ),
                    );
                  },
                  icon: Icon(Icons.logout_rounded, color: colorScheme.error),
                  label: Text(
                    l10n.settingsDetailProfileLogOut,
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

  String _getSyncStatusString(AuthRestoreStatus status, AppLocalizations l10n) {
    return switch (status) {
      AuthRestoreStatus.restoring => l10n.settingsSyncRestoring,
      AuthRestoreStatus.bootstrapRestored => l10n.settingsSyncComplete,
      AuthRestoreStatus.normalPullComplete => l10n.settingsSyncConnected,
      AuthRestoreStatus.syncFailed => l10n.cloudStatusSyncFailed,
      AuthRestoreStatus.pendingOffline => l10n.settingsSyncPendingOffline,
      AuthRestoreStatus.failed => l10n.settingsSyncFailed,
      AuthRestoreStatus.blocked => l10n.settingsSyncBlocked,
      AuthRestoreStatus.idle => l10n.settingsSyncConnected,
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

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final isBn = l10n.localeName == 'bn';

    return SettingsDetailScaffold(
      title: isBn ? 'অ্যাপ পরিচিতি' : 'About App',
      subtitle: isBn
          ? 'অ্যাপ ও ডেভেলপার সম্পর্কিত তথ্য'
          : 'Information about app and developer',
      icon: Icons.info_outline_rounded,
      accent: tokens.primaryAccent,
      children: [
        SettingsSectionCard(
          title: isBn ? 'অ্যাপলিকেশন' : 'Application',
          child: Column(
            children: [
              FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snapshot) {
                  final versionText = snapshot.hasData
                      ? 'v${snapshot.data!.version} (${snapshot.data!.buildNumber})'
                      : 'v2.0.0';
                  return SettingsActionTile(
                    icon: Icons.mosque_rounded,
                    title: 'Islamic Amal Tracker',
                    subtitle: '${isBn ? "ভার্সন" : "Version"}: $versionText',
                    accent: tokens.successColor,
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'Islamic Amal Tracker',
                        applicationVersion: snapshot.hasData
                            ? snapshot.data!.version
                            : '2.0.0',
                        applicationIcon: PremiumRoundIconBadge(
                          icon: Icons.mosque_rounded,
                          accent: tokens.successColor,
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: isBn ? 'ডেভেলপার' : 'Developer',
          child: Column(
            children: [
              SettingsActionTile(
                icon: Icons.code_rounded,
                title: isBn ? 'সালেক বিন হোসাইন' : 'Salek Bin Hossain',
                subtitle: 'Effy tech',
                accent: tokens.primaryAccent,
                onTap: () {},
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.email_rounded,
                title: isBn ? 'যোগাযোগ করুন' : 'Contact Developer',
                subtitle: 'alifsalek.as@gmail.com',
                accent: tokens.primaryAccent,
                onTap: () async {
                  final emailUri = Uri(
                    scheme: 'mailto',
                    path: 'alifsalek.as@gmail.com',
                    queryParameters: {
                      'subject': 'Islamic Amal Tracker Inquiry',
                    },
                  );
                  if (await canLaunchUrl(emailUri)) {
                    await launchUrl(emailUri);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
