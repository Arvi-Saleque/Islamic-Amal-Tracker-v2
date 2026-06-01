import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_tokens.dart';

import 'settings_action_tile.dart';
import 'settings_section_card.dart';

/// Settings card displaying Supabase cloud identity status and linking controls.
class CloudSyncAuthCard extends ConsumerWidget {
  const CloudSyncAuthCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authNotifierProvider);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return SettingsSectionCard(
      title: l10n.cloudBackupAndSync,
      description:
          'Keep your daily prayers, habits, reflection journals, '
          'and dhikr logs safely backed up and synced.',
      child: Column(
        children: [
          if (authState is AuthAuthenticated) ...[
            SettingsActionTile(
              icon: Icons.cloud_done_rounded,
              title: authState.user.displayName ?? 'Linked Cloud Account',
              subtitle: 'Status: Connected (${authState.user.email})',
              accent: tokens.primaryAccent,
              onTap: () {},
              trailing: TextButton(
                onPressed: () {
                  ref.read(authNotifierProvider.notifier).signOut();
                },
                child: Text(
                  l10n.signOut,
                  style: TextStyle(
                    color: colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ] else if (authState is AuthAccountMismatch) ...[
            SettingsActionTile(
              icon: Icons.cloud_off_rounded,
              title: l10n.accountMismatch,
              subtitle: 'Cloud binding blocked to protect local data.',
              accent: colorScheme.error,
              onTap: () => context.push('/auth/mismatch'),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              ),
            ),
          ] else ...[
            SettingsActionTile(
              icon: Icons.cloud_queue_rounded,
              title: 'Cloud Backup Inactive',
              subtitle: 'Sign in to sync your local data safely.',
              accent: tokens.textSecondary,
              onTap: () => context.push('/auth/signin'),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
