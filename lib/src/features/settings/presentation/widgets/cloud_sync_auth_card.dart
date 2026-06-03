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
              icon: _cloudIcon(authState.restoreStatus),
              title: authState.user.displayName ?? 'Linked Cloud Account',
              subtitle:
                  '${_cloudStatusLabel(authState.restoreStatus)} '
                  '(${authState.user.email})'
                  '${authState.restoreStatus == AuthRestoreStatus.failed && authState.restoreMessage != null ? '\nError: ${authState.restoreMessage}' : ''}',
              accent: _cloudAccent(
                authState.restoreStatus,
                tokens.primaryAccent,
                colorScheme,
              ),
              onTap: () {},
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (authState.restoreStatus == AuthRestoreStatus.restoring)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          tokens.primaryAccent,
                        ),
                      ),
                    )
                  else if (_canRetryRestore(authState.restoreStatus))
                    TextButton(
                      onPressed: () {
                        ref
                            .read(authNotifierProvider.notifier)
                            .retryBootstrapRestore();
                      },
                      child: const Text('Retry'),
                    ),
                  TextButton(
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
                ],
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

IconData _cloudIcon(AuthRestoreStatus status) {
  return switch (status) {
    AuthRestoreStatus.restoring => Icons.cloud_sync_rounded,
    AuthRestoreStatus.pendingOffline => Icons.cloud_off_rounded,
    AuthRestoreStatus.failed ||
    AuthRestoreStatus.blocked => Icons.cloud_off_rounded,
    AuthRestoreStatus.bootstrapRestored ||
    AuthRestoreStatus.normalPullComplete ||
    AuthRestoreStatus.idle => Icons.cloud_done_rounded,
  };
}

String _cloudStatusLabel(AuthRestoreStatus status) {
  return switch (status) {
    AuthRestoreStatus.restoring => 'Status: Restoring cloud backup',
    AuthRestoreStatus.bootstrapRestored => 'Status: Restore complete',
    AuthRestoreStatus.normalPullComplete => 'Status: Connected',
    AuthRestoreStatus.pendingOffline => 'Status: Restore pending offline',
    AuthRestoreStatus.failed => 'Signed in, but restore failed',
    AuthRestoreStatus.blocked => 'Status: Restore blocked',
    AuthRestoreStatus.idle => 'Status: Connected',
  };
}

Color _cloudAccent(
  AuthRestoreStatus status,
  Color defaultAccent,
  ColorScheme colorScheme,
) {
  return switch (status) {
    AuthRestoreStatus.failed || AuthRestoreStatus.blocked => colorScheme.error,
    AuthRestoreStatus.pendingOffline => colorScheme.tertiary,
    _ => defaultAccent,
  };
}

bool _canRetryRestore(AuthRestoreStatus status) {
  return status == AuthRestoreStatus.failed ||
      status == AuthRestoreStatus.pendingOffline;
}
