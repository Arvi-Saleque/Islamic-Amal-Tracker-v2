import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/sync/application/phase6_manual_push_controller.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'settings_detail_pages.dart';
import 'widgets/settings_action_tile.dart';
import 'widgets/settings_section_card.dart';
import 'widgets/settings_showcase.dart';
import 'widgets/debug_data_card.dart';
import '../../app_guide/presentation/app_guide_screen.dart';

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

        // Section 1 — GENERAL (সাধারণ)
        SettingsSectionCard(
          title: l10n.localeName == 'bn' ? 'সাধারণ' : 'GENERAL',
          child: Column(
            children: [
              SettingsActionTile(
                icon: Icons.palette_rounded,
                title: l10n.settingsTileAppearanceLanguage,
                subtitle: l10n.settingsTileAppearanceLanguageSubtitle,
                accent: tokens.settingsAccent,
                onTap: () =>
                    _openDetail(context, const AppearanceAndLanguagePage()),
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
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Section 2 — IBADAH & TIME (ইবাদত ও সময়)
        SettingsSectionCard(
          title: l10n.localeName == 'bn' ? 'ইবাদত ও সময়' : 'IBADAH & TIME',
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
                      ? '${authState.user.displayName ?? authState.user.email} • ${l10n.localeName == 'bn' ? 'সিঙ্ক সংযুক্ত' : 'Sync connected'}'
                      : (l10n.localeName == 'bn'
                          ? 'Cloud backup ও sync চালু করতে sign in করুন'
                          : 'Sign in to enable cloud backup and sync'),
                  accent: authState is AuthAuthenticated
                      ? tokens.primaryAccent
                      : tokens.textSecondary,
                  onTap: () => _openDetail(context, const ProfileDetailPage()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Section 4 — HELP & ABOUT (হেল্প ও পরিচিতি)
        SettingsSectionCard(
          title: l10n.localeName == 'bn' ? 'হেল্প ও পরিচিতি' : 'HELP & ABOUT',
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
                icon: Icons.bug_report_rounded,
                title: l10n.localeName == 'bn' ? 'বাগ/ভুল রিপোর্ট করুন' : 'Report an Issue',
                subtitle: l10n.localeName == 'bn'
                    ? 'বাগ, ভুল তথ্য বা পরামর্শ জানান'
                    : 'Report bugs, errors or suggestions',
                accent: tokens.dangerColor,
                onTap: () => _sendFeedbackEmail(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.info_outline_rounded,
                title: l10n.localeName == 'bn'
                    ? 'ইসলামিক আমল ট্র্যাকার সম্পর্কে'
                    : 'About Islamic Amal Tracker',
                subtitle: l10n.localeName == 'bn'
                    ? 'ডেভেলপার এবং অ্যাপ ভার্সন'
                    : 'Developer and app version',
                accent: tokens.textSecondary,
                onTap: () => _openDetail(context, const AboutPage()),
              ),
            ],
          ),
        ),

        // Section 5 — DEVELOPER TOOLS (শুধু debug build-এ)
        if (!kReleaseMode) ...[
          const SizedBox(height: AppSpacing.lg),
          const DebugDataCard(),
        ],

        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Future<void> _sendFeedbackEmail(BuildContext context) async {
    final emailUri = Uri(
      scheme: 'mailto',
      path: 'alifsalek.as@gmail.com',
      queryParameters: {
        'subject': 'Islamic Amal Tracker Feedback / Issue Report',
      },
    );
    try {
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).localeName == 'bn'
                    ? 'মেইল অ্যাপ খোলা যাচ্ছে না। অনুগ্রহ করে alifsalek.as@gmail.com ঠিকানায় মেইল করুন।'
                    : 'Could not launch mail client. Please email alifsalek.as@gmail.com',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error launching email client: $e'),
          ),
        );
      }
    }
  }

  void _openDetail(BuildContext context, Widget page) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => page));
  }
}
