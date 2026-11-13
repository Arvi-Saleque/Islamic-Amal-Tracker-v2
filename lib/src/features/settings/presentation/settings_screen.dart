import 'package:flutter/foundation.dart';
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
import 'settings_expansion_pages.dart';
import 'widgets/settings_action_tile.dart';
import 'widgets/settings_section_card.dart';
import 'widgets/settings_showcase.dart';
import 'widgets/debug_data_card.dart';
import '../../app_guide/presentation/app_guide_screen.dart';
import '../../../core/feature_flags.dart';
import '../../../core/platform/app_platform.dart';
import '../../mentor/presentation/mentor_screen.dart';
import '../../prayer/presentation/jamaah_times_screen.dart';
import '../../strict/presentation/daily_limits_screen.dart';
import '../../strict/presentation/focus_lock_screen.dart';
import '../../strict/presentation/salah_lock_screen.dart';
import '../../strict/presentation/sleep_lock_screen.dart';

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
    final autoSyncHealth = ref.watch(autoSyncHealthProvider);
    final syncNeedsAttention =
        authState is AuthAuthenticated &&
        (authState.restoreStatus == AuthRestoreStatus.syncFailed ||
            authState.restoreStatus == AuthRestoreStatus.failed ||
            authState.restoreStatus == AuthRestoreStatus.blocked ||
            autoSyncHealth.status == AutoSyncHealthStatus.failed);
    final syncStatusLabel = syncNeedsAttention
        ? (l10n.localeName == 'bn'
              ? 'সিঙ্কে সমস্যা হয়েছে'
              : 'Sync needs attention')
        : (l10n.localeName == 'bn' ? 'সিঙ্ক সংযুক্ত' : 'Sync connected');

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

        // Section 1 — GENERAL (সাধারণ)
        SettingsSectionCard(
          title: l10n.localeName == 'bn' ? 'সাধারণ' : 'GENERAL',
          child: Column(
            children: [
              SettingsShowcase.buildAppearanceTarget(
                context: context,
                child: SettingsActionTile(
                  icon: Icons.palette_rounded,
                  title: l10n.settingsTileAppearanceLanguage,
                  subtitle: l10n.settingsTileAppearanceLanguageSubtitle,
                  accent: tokens.settingsAccent,
                  onTap: () =>
                      _openDetail(context, const AppearanceAndLanguagePage()),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.text_fields_rounded,
                title: l10n.settingsTileTextReading,
                subtitle: l10n.settingsTileTextReadingSubtitle,
                accent: tokens.duaAccent,
                onTap: () =>
                    _openDetail(context, const TextReadingSettingsPage()),
              ),
              if (hasAndroidNativeFeatures) ...[
                const SizedBox(height: AppSpacing.sm),
                SettingsShowcase.buildWidgetTarget(
                  context: context,
                  child: SettingsActionTile(
                    icon: Icons.widgets_rounded,
                    title: l10n.localeName == 'bn'
                        ? 'Home Screen Widgets'
                        : 'Home Screen Widgets',
                    subtitle: l10n.localeName == 'bn'
                        ? 'Prayer, Amal ও Dhikr widget সেটআপ করুন'
                        : 'Set up Prayer, Amal and Dhikr widgets',
                    accent: tokens.amalAccent,
                    onTap: () =>
                        _openDetail(context, const HomeScreenWidgetsPage()),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Section 2 — IBADAH & DEVICE (ইবাদত ও ডিভাইস)
        SettingsSectionCard(
          title: l10n.localeName == 'bn' ? 'ইবাদত ও ডিভাইস' : 'IBADAH & DEVICE',
          child: Column(
            children: [
              SettingsActionTile(
                icon: Icons.mosque_rounded,
                title: l10n.settingsTilePrayerCalendar,
                subtitle: l10n.settingsTilePrayerCalendarSubtitle,
                accent: tokens.prayerAccent,
                onTap: () =>
                    _openDetail(context, const PrayerTimeSettingsPage()),
              ),
              // The mosque's jamaat times (reminders, salah lock, texts).
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.groups_rounded,
                title: l10n.jamaahTimesTitle,
                subtitle: l10n.jamaahTimesSubtitle,
                accent: tokens.prayerAccent,
                onTap: () => _openDetail(context, const JamaahTimesScreen()),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.notifications_active_rounded,
                title: l10n.settingsRemindersTitle,
                subtitle: l10n.settingsRemindersSubtitle,
                accent: tokens.warningColor,
                onTap: () =>
                    _openDetail(context, const RemindersSettingsPage()),
              ),
              if (!kIsWeb &&
                  defaultTargetPlatform == TargetPlatform.android) ...[
                const SizedBox(height: AppSpacing.sm),
                SettingsActionTile(
                  icon: Icons.lock_clock_rounded,
                  title: l10n.salahLockTitle,
                  subtitle: l10n.salahLockSubtitle,
                  accent: tokens.prayerAccent,
                  onTap: () => _openDetail(context, const SalahLockScreen()),
                ),
                const SizedBox(height: AppSpacing.sm),
                SettingsActionTile(
                  icon: Icons.center_focus_strong_rounded,
                  title: l10n.focusLockTitle,
                  subtitle: l10n.focusLockSubtitle,
                  accent: tokens.primaryAccent,
                  onTap: () => _openDetail(context, const FocusLockScreen()),
                ),
                const SizedBox(height: AppSpacing.sm),
                SettingsActionTile(
                  icon: Icons.bedtime_rounded,
                  title: l10n.sleepLockTitle,
                  subtitle: l10n.sleepLockSubtitle,
                  accent: tokens.primaryAccent,
                  onTap: () => _openDetail(context, const SleepLockScreen()),
                ),
                const SizedBox(height: AppSpacing.sm),
                SettingsActionTile(
                  icon: Icons.hourglass_bottom_rounded,
                  title: l10n.dailyLimitTitle,
                  subtitle: l10n.dailyLimitSubtitle,
                  accent: tokens.warningColor,
                  onTap: () => _openDetail(context, const DailyLimitsScreen()),
                ),
                const SizedBox(height: AppSpacing.sm),
                SettingsActionTile(
                  icon: Icons.admin_panel_settings_rounded,
                  title: l10n.localeName == 'bn'
                      ? 'Device Permissions'
                      : 'Device Permissions',
                  subtitle: l10n.localeName == 'bn'
                      ? 'Alarm, notification ও background access পরীক্ষা করুন'
                      : 'Check alarm, notification and background access',
                  accent: tokens.warningColor,
                  onTap: () =>
                      _openDetail(context, const DevicePermissionsPage()),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Section 3 — ACCOUNT (অ্যাকাউন্ট)
        SettingsSectionCard(
          title: l10n.localeName == 'bn' ? 'অ্যাকাউন্ট' : 'ACCOUNT',
          child: Column(
            children: [
              SettingsShowcase.buildProfileTarget(
                context: context,
                child: SettingsActionTile(
                  icon: authState is AuthAuthenticated
                      ? Icons.account_circle_rounded
                      : Icons.account_circle_outlined,
                  title: l10n.settingsProfileTitle,
                  subtitle: authState is AuthAuthenticated
                      ? '${authState.user.displayName ?? authState.user.email} • $syncStatusLabel'
                      : (l10n.localeName == 'bn'
                            ? 'Cloud backup ও sync চালু করতে sign in করুন'
                            : 'Sign in to enable cloud backup and sync'),
                  accent: syncNeedsAttention
                      ? Theme.of(context).colorScheme.error
                      : authState is AuthAuthenticated
                      ? tokens.primaryAccent
                      : tokens.textSecondary,
                  onTap: () => _openDetail(context, const ProfileDetailPage()),
                ),
              ),
              // Phase 6a: share own progress with a mentor (held back,
              // see FeatureFlags.mentor).
              if (FeatureFlags.mentor) ...[
                const SizedBox(height: AppSpacing.sm),
                SettingsActionTile(
                  icon: Icons.school_rounded,
                  title: l10n.mentorTitle,
                  subtitle: l10n.mentorSubtitle,
                  accent: tokens.primaryAccent,
                  onTap: () => _openDetail(context, const MentorScreen()),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Section 4 — HELP & SUPPORT (হেল্প ও সাপোর্ট)
        SettingsSectionCard(
          title: l10n.localeName == 'bn' ? 'হেল্প ও সাপোর্ট' : 'HELP & SUPPORT',
          child: Column(
            children: [
              SettingsShowcase.buildAppGuideTarget(
                context: context,
                child: SettingsActionTile(
                  icon: Icons.help_outline_rounded,
                  title: l10n.settingsAppGuideTitle,
                  subtitle: l10n.settingsAppGuideSubtitle,
                  accent: tokens.textSecondary,
                  onTap: () => _openDetail(context, const AppGuideScreen()),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.support_agent_rounded,
                title: l10n.localeName == 'bn'
                    ? 'Help & Support'
                    : 'Help & Support',
                subtitle: l10n.localeName == 'bn'
                    ? 'FAQ ও সাধারণ প্রশ্নের উত্তর'
                    : 'FAQ and common questions',
                accent: tokens.infoColor,
                onTap: () => _openDetail(context, const HelpSupportPage()),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.favorite_rounded,
                title: l10n.localeName == 'bn'
                    ? 'Support the App'
                    : 'Support the App',
                subtitle: l10n.localeName == 'bn'
                    ? 'App share করুন এবং rating দিন'
                    : 'Share the app and leave a rating',
                accent: tokens.primaryAccent,
                onTap: () => _openDetail(context, const SupportAppPage()),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Section 5 — CONTACT & FEEDBACK (যোগাযোগ ও ফিডব্যাক)
        const ContactFeedbackCard(),
        const SizedBox(height: AppSpacing.lg),

        // Section 5 — ABOUT & LEGAL (পরিচিতি ও আইনগত তথ্য)
        SettingsSectionCard(
          title: l10n.localeName == 'bn'
              ? 'পরিচিতি ও আইনগত তথ্য'
              : 'ABOUT & LEGAL',
          child: SettingsActionTile(
            icon: Icons.info_outline_rounded,
            title: l10n.localeName == 'bn' ? 'About & Legal' : 'About & Legal',
            subtitle: l10n.localeName == 'bn'
                ? 'App version, developer, privacy ও licenses'
                : 'App version, developer, privacy and licenses',
            accent: tokens.successColor,
            onTap: () => _openDetail(context, const AboutLegalPage()),
          ),
        ),

        // Section 6 — DEVELOPER TOOLS (শুধু debug build-এ)
        if (!kReleaseMode) ...[
          const SizedBox(height: AppSpacing.lg),
          const DebugDataCard(),
        ],

        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  void _openDetail(BuildContext context, Widget page) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => page));
  }
}
