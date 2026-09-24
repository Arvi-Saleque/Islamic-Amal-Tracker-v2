import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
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
    final autoSyncHealth = ref.watch(autoSyncHealthProvider);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return SettingsSectionCard(
      title: l10n.cloudBackupAndSync,
      description: l10n.cloudBackupAndSyncSubtitle,
      child: Column(
        children: [
          if (authState is AuthAuthenticated) ...[
            Builder(
              builder: (context) {
                final autoSyncFailed =
                    autoSyncHealth.status == AutoSyncHealthStatus.failed &&
                    (authState.restoreStatus == AuthRestoreStatus.idle ||
                        authState.restoreStatus ==
                            AuthRestoreStatus.bootstrapRestored ||
                        authState.restoreStatus ==
                            AuthRestoreStatus.normalPullComplete);
                final autoSyncRunning =
                    autoSyncHealth.status == AutoSyncHealthStatus.running;
                final errorMessage = autoSyncFailed
                    ? autoSyncHealth.errorMessage
                    : authState.restoreMessage;

                return SettingsActionTile(
                  icon: autoSyncFailed
                      ? Icons.cloud_off_rounded
                      : _cloudIcon(authState.restoreStatus),
                  title: authState.user.displayName ?? l10n.cloudLinkedAccount,
                  subtitle:
                      '${autoSyncFailed ? l10n.cloudStatusSyncFailed : _cloudStatusLabel(authState.restoreStatus, l10n)} '
                      '(${authState.user.email})'
                      '${errorMessage != null ? '\nError: $errorMessage' : ''}',
                  accent: autoSyncFailed
                      ? colorScheme.error
                      : _cloudAccent(
                          authState.restoreStatus,
                          tokens.primaryAccent,
                          colorScheme,
                        ),
                  onTap: () {},
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (authState.restoreStatus ==
                              AuthRestoreStatus.restoring ||
                          autoSyncRunning)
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
                      else if (autoSyncFailed ||
                          _canRetryRestore(authState.restoreStatus))
                        TextButton(
                          onPressed: () {
                            if (autoSyncFailed) {
                              ref.read(appSyncServiceProvider).requestSync();
                            } else {
                              ref
                                  .read(authNotifierProvider.notifier)
                                  .retryBootstrapRestore();
                            }
                          },
                          child: Text(l10n.cloudRetryBtn),
                        ),
                      TextButton(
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
                );
              },
            ),
          ] else if (authState is AuthAccountMismatch) ...[
            SettingsActionTile(
              icon: Icons.cloud_off_rounded,
              title: l10n.accountMismatch,
              subtitle: l10n.cloudAccountMismatchSubtitle,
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
              title: l10n.cloudBackupInactive,
              subtitle: l10n.cloudBackupInactiveSubtitle,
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
    AuthRestoreStatus.syncFailed ||
    AuthRestoreStatus.failed ||
    AuthRestoreStatus.blocked => Icons.cloud_off_rounded,
    AuthRestoreStatus.bootstrapRestored ||
    AuthRestoreStatus.normalPullComplete ||
    AuthRestoreStatus.idle => Icons.cloud_done_rounded,
  };
}

String _cloudStatusLabel(AuthRestoreStatus status, AppLocalizations l10n) {
  return switch (status) {
    AuthRestoreStatus.restoring => l10n.cloudStatusRestoring,
    AuthRestoreStatus.bootstrapRestored => l10n.cloudStatusRestoreComplete,
    AuthRestoreStatus.normalPullComplete => l10n.cloudStatusConnected,
    AuthRestoreStatus.syncFailed => l10n.cloudStatusSyncFailed,
    AuthRestoreStatus.pendingOffline => l10n.cloudStatusRestorePending,
    AuthRestoreStatus.failed => l10n.cloudStatusRestoreFailed,
    AuthRestoreStatus.blocked => l10n.cloudStatusRestoreBlocked,
    AuthRestoreStatus.idle => l10n.cloudStatusConnected,
  };
}

Color _cloudAccent(
  AuthRestoreStatus status,
  Color defaultAccent,
  ColorScheme colorScheme,
) {
  return switch (status) {
    AuthRestoreStatus.syncFailed ||
    AuthRestoreStatus.failed ||
    AuthRestoreStatus.blocked => colorScheme.error,
    AuthRestoreStatus.pendingOffline => colorScheme.tertiary,
    _ => defaultAccent,
  };
}

bool _canRetryRestore(AuthRestoreStatus status) {
  return status == AuthRestoreStatus.syncFailed ||
      status == AuthRestoreStatus.failed ||
      status == AuthRestoreStatus.pendingOffline;
}
