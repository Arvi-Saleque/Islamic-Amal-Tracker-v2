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
import 'widgets/settings_menu_card.dart';
import 'widgets/settings_showcase.dart';

import '../../../core/onboarding/application/showcase_tour_controller.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import 'package:showcaseview/showcaseview.dart';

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
        // Profile Card
        SettingsShowcase.buildProfileTarget(
          context: context,
          child: authState is AuthAuthenticated
              ? SettingsMenuCard(
                  icon: Icons.account_circle_rounded,
                  title: 'Profile',
                  subtitle:
                      'Logged in as ${authState.user.displayName ?? authState.user.email}',
                  accent: tokens.primaryAccent,
                  onTap: () => _openDetail(context, const ProfileDetailPage()),
                )
              : SettingsMenuCard(
                  icon: Icons.account_circle_outlined,
                  title: 'Profile (Not Signed In)',
                  subtitle: 'Sign in to sync and back up your tracker data.',
                  accent: tokens.textSecondary,
                  onTap: () => _openDetail(context, const ProfileDetailPage()),
                ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsShowcase.buildAppGuideTarget(
          context: context,
          child: SettingsMenuCard(
            icon: Icons.help_outline_rounded,
            title: l10n.settingsAppGuideTitle,
            subtitle: l10n.settingsAppGuideSubtitle,
            accent: tokens.primaryAccent,
            onTap: () => _openDetail(context, const AppGuidePage()),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsMenuCard(
          icon: Icons.cloud_sync_rounded,
          title: 'Cloud Backup & Sync',
          subtitle: 'Sign in, backup, restore, and sync your tracker data.',
          accent: tokens.primaryAccent,
          onTap: () => _openDetail(context, const CloudBackupSyncPage()),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsMenuCard(
          icon: Icons.palette_rounded,
          title: 'Theme & Appearance',
          subtitle: 'Choose your app theme and visual style.',
          accent: tokens.settingsAccent,
          onTap: () => _openDetail(context, const ThemeAppearancePage()),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsMenuCard(
          icon: Icons.schedule_rounded,
          title: 'Time Selection Style',
          subtitle: 'Choose analog or digital time picker style.',
          accent: tokens.primaryAccent,
          onTap: () => _openDetail(context, const TimeSelectionStylePage()),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsMenuCard(
          icon: Icons.translate_rounded,
          title: 'Language',
          subtitle: 'Select app language and text preference.',
          accent: tokens.duaAccent,
          onTap: () => _openDetail(context, const LanguageSettingsPage()),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsMenuCard(
          icon: Icons.mosque_rounded,
          title: 'Prayer Time Settings',
          subtitle: 'Manage location and prayer calculation settings.',
          accent: tokens.prayerAccent,
          onTap: () => _openDetail(context, const PrayerTimeSettingsPage()),
        ),

        SettingsMenuCard(
          icon: Icons.lock_rounded,
          title: 'Privacy & Data',
          subtitle: 'Review local-first storage and privacy information.',
          accent: tokens.successColor,
          onTap: () => _openDetail(context, const PrivacyDataPage()),
        ),
        const SizedBox(height: AppSpacing.md),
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
