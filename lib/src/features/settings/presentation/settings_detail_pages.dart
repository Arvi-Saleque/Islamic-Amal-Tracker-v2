import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/sync/application/phase6_manual_push_controller.dart';
import '../../../core/theme/app_theme_tokens.dart';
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
