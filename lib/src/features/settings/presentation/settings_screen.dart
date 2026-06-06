import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/sync/application/phase6_manual_push_controller.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'settings_detail_pages.dart';
import 'widgets/settings_header_card.dart';
import 'widgets/settings_menu_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref
            .read(phase6ManualPushControllerProvider.notifier)
            .refreshDiagnostics();
        await ref.read(appSyncServiceProvider).requestSync();
      },
      children: [
        SettingsHeaderCard(
          title: l10n.settings,
          subtitle: l10n.settingsSubtitle,
        ),
        const SizedBox(height: 24),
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
        const SizedBox(height: AppSpacing.md),
        SettingsMenuCard(
          icon: Icons.notifications_active_rounded,
          title: 'Reminders',
          subtitle: 'Manage notifications and alarm reliability.',
          accent: tokens.warningColor,
          onTap: () => _openDetail(context, const RemindersSettingsPage()),
        ),
        const SizedBox(height: AppSpacing.md),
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
