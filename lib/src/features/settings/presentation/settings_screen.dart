import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/sync/application/phase6_manual_push_controller.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'settings_detail_pages.dart';
import 'widgets/settings_showcase.dart';
import 'strong_alarm_readiness_screen.dart';

import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleShowcaseStart();
    });
  }

  void _handleShowcaseStart() {
    if (!mounted) return;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = SettingsShowcase.config(context);

    if (pendingReplay == ShowcaseTourId.settings) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.settings) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final authState = ref.watch(authNotifierProvider);

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref
            .read(phase6ManualPushControllerProvider.notifier)
            .refreshDiagnostics();
        await ref.read(appSyncServiceProvider).requestSync();
      },
      children: [
        PremiumScreenHeader(
          title: l10n.settings,
          subtitle: l10n.settingsSubtitle,
          icon: Icons.settings_rounded,
          accent: tokens.settingsAccent,
        ),
        const SizedBox(height: 24),

        // Account & Backup
        _SettingsGroup(
          title: l10n.settingsGroupAccountBackup, // TODO: use l10n
          accent: tokens.primaryAccent,
          children: [
            SettingsShowcase.buildProfileTarget(
              context: context,
              child: _SettingsTile(
                icon: authState is AuthAuthenticated
                    ? Icons.account_circle_rounded
                    : Icons.account_circle_outlined,
                title: l10n.settingsProfileTitle, // TODO: l10n
                subtitle: authState is AuthAuthenticated
                    ? l10n.settingsProfileSubtitleLoggedIn(
                        authState.user.displayName ?? authState.user.email,
                      )
                    : l10n.settingsProfileSubtitleLoggedOut,
                accent: authState is AuthAuthenticated
                    ? tokens.primaryAccent
                    : tokens.textSecondary,
                onTap: () => _openDetail(context, const ProfileDetailPage()),
              ),
            ),
            _SettingsTile(
              icon: Icons.cloud_sync_rounded,
              title: l10n.settingsCloudSyncTitle, // TODO: l10n
              subtitle: l10n.settingsCloudSyncSubtitle,
              accent: tokens.primaryAccent,
              trailing: authState is AuthAuthenticated
                  ? _buildStatusBadge(
                      context,
                      l10n.settingsCloudSyncBadgeSynced,
                      tokens.successColor,
                    )
                  : null,
              onTap: () => _openDetail(context, const CloudBackupSyncPage()),
            ),
          ],
        ),

        // Personalization
        _SettingsGroup(
          title: l10n.settingsGroupPersonalization, // TODO: l10n
          accent: tokens.settingsAccent,
          children: [
            _SettingsTile(
              icon: Icons.palette_rounded,
              title: l10n.settingsThemeAppearanceTitle,
              subtitle: l10n.settingsThemeAppearanceSubtitle,
              accent: tokens.settingsAccent,
              onTap: () => _openDetail(context, const ThemeAppearancePage()),
            ),
            _SettingsTile(
              icon: Icons.translate_rounded,
              title: l10n.settingsLanguageTitle,
              subtitle: l10n.settingsLanguageSubtitle,
              accent: tokens.duaAccent,
              onTap: () => _openDetail(context, const LanguageSettingsPage()),
            ),
            _SettingsTile(
              icon: Icons.schedule_rounded,
              title: l10n.settingsTimeStyleTitle,
              subtitle: l10n.settingsTimeStyleSubtitle,
              accent: tokens.primaryAccent,
              onTap: () => _openDetail(context, const TimeSelectionStylePage()),
            ),
          ],
        ),

        // Prayer & Reminders
        _SettingsGroup(
          title: l10n.settingsGroupPrayerReminders,
          accent: tokens.prayerAccent,
          children: [
            _SettingsTile(
              icon: Icons.mosque_rounded,
              title: l10n.settingsPrayerTimeTitle,
              subtitle: l10n.settingsPrayerTimeSubtitle,
              accent: tokens.prayerAccent,
              onTap: () => _openDetail(context, const PrayerTimeSettingsPage()),
            ),
            _SettingsTile(
              icon: Icons.notifications_active_rounded,
              title: l10n.settingsRemindersTitle,
              subtitle: l10n.settingsRemindersSubtitle,
              accent: tokens.warningColor,
              onTap: () => _openDetail(context, const RemindersSettingsPage()),
            ),
            _SettingsTile(
              icon: Icons.volume_up_rounded,
              title: l10n.settingsStrongAlarmTitle,
              subtitle: l10n.settingsStrongAlarmSubtitle,
              accent: tokens.warningColor,
              onTap: () =>
                  _openDetail(context, const StrongAlarmReadinessScreen()),
            ),
          ],
        ),

        // Privacy & Data
        _SettingsGroup(
          title: l10n.settingsGroupPrivacyData,
          accent: tokens.successColor,
          children: [
            _SettingsTile(
              icon: Icons.lock_rounded,
              title: l10n.settingsPrivacyTitle,
              subtitle: l10n.settingsPrivacySubtitle,
              accent: tokens.successColor,
              onTap: () => _openDetail(context, const PrivacyDataPage()),
            ),
            _SettingsTile(
              icon: Icons.people_rounded,
              title: l10n.settingsFriendSharingTitle,
              subtitle: l10n.settingsFriendSharingSubtitle,
              accent: tokens.successColor,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.settingsComingSoon)),
                );
              },
            ),
            _SettingsTile(
              icon: Icons.data_usage_rounded,
              title: l10n.settingsDataManagementTitle,
              subtitle: l10n.settingsDataManagementSubtitle,
              accent: tokens.successColor,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.settingsComingSoon)),
                );
              },
            ),
          ],
        ),

        // Help & App
        _SettingsGroup(
          title: l10n.settingsGroupHelpApp,
          accent: tokens.primaryAccent,
          children: [
            SettingsShowcase.buildAppGuideTarget(
              context: context,
              child: _SettingsTile(
                icon: Icons.help_outline_rounded,
                title: l10n.settingsAppGuideTitle,
                subtitle: l10n.settingsAppGuideSubtitle,
                accent: tokens.primaryAccent,
                onTap: () => _openDetail(context, const AppGuidePage()),
              ),
            ),
            _SettingsTile(
              icon: Icons.info_outline_rounded,
              title: l10n.settingsAboutAppTitle,
              subtitle: l10n.settingsAboutAppSubtitle,
              accent: tokens.primaryAccent,
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'Islamic Amal Tracker',
                  applicationVersion: '2.0.0',
                  applicationIcon: PremiumRoundIconBadge(
                    icon: Icons.mosque_rounded,
                    accent: tokens.successColor,
                  ),
                );
              },
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  void _openDetail(BuildContext context, Widget page) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => page));
  }

  Widget _buildStatusBadge(BuildContext context, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.title,
    required this.children,
    this.accent,
  });

  final String title;
  final List<Widget> children;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final groupAccent = accent ?? tokens.primaryAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              color: groupAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        PremiumCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: tokens.textMuted.withValues(alpha: 0.1),
                    indent: AppSpacing.xl + 36, // Align with text roughly
                  ),
                children[i],
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              PremiumRoundIconBadge(
                icon: icon,
                accent: effectiveAccent,
                size: 36,
                iconSize: 18,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                        height: AppLineHeights.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (trailing != null)
                trailing!
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
