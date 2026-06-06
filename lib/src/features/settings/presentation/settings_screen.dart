import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/application/phase6_manual_push_controller.dart';
import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../../core/sync/data/local_data_adoption_service.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/appearance_settings_card.dart';
import 'widgets/cloud_sync_auth_card.dart';
import 'widgets/danger_zone_card.dart';
import 'widgets/debug_data_card.dart';
import 'widgets/friend_sharing_settings_card.dart';
import 'widgets/language_settings_card.dart';
import 'widgets/notification_settings_card.dart';
import 'widgets/prayer_settings_summary_card.dart';
import 'widgets/privacy_data_card.dart';
import 'widgets/settings_header_card.dart';
import 'widgets/time_picker_style_settings_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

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
        Center(
          child: ElevatedButton(
            onPressed: () async {
              final authState = ref.read(authNotifierProvider);
              final userId = authState is AuthAuthenticated
                  ? authState.user.id
                  : null;
              if (userId != null) {
                await ref
                    .read(localDataAdoptionServiceProvider)
                    .repairMissingDefaultCategories(userId);
                ref.invalidate(phase6ManualPushControllerProvider);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Repair script executed and sync triggered!'),
                  ),
                );
              }
            },
            child: const Text('Force Repair Sync (Debug)'),
          ),
        ),
        const SizedBox(height: 24),
        const CloudSyncAuthCard(),
        const SizedBox(height: AppSpacing.md),
        const FriendSharingSettingsCard(),
        const SizedBox(height: AppSpacing.md),
        const AppearanceSettingsCard(),
        const SizedBox(height: AppSpacing.md),
        const TimePickerStyleSettingsCard(),
        const SizedBox(height: AppSpacing.md),
        const LanguageSettingsCard(),
        const SizedBox(height: AppSpacing.md),
        const PrayerSettingsSummaryCard(),
        const SizedBox(height: AppSpacing.md),
        const NotificationSettingsCard(),
        const SizedBox(height: AppSpacing.md),
        const PrivacyDataCard(),
        const SizedBox(height: AppSpacing.md),
        const DebugDataCard(),
        const SizedBox(height: AppSpacing.md),
        const DangerZoneCard(),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}
