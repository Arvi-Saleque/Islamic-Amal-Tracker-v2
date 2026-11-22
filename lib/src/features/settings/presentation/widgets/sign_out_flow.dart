import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/application/auth_notifier.dart';
import '../../../../../core/auth/data/local_account_data_cleanup_service.dart';
import '../../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/feedback/premium_confirm_dialog.dart';

/// Signs out and tells the user what is in the way when it can't.
///
/// When the only unsynced work is changes the server keeps refusing, they
/// would block the sign-out forever, so the user is asked whether to sign
/// out anyway and drop them.
Future<void> runSignOutFlow(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showPremiumConfirmDialog(
    context: context,
    title: l10n.signOutConfirmTitle,
    content: l10n.signOutConfirmBody,
    cancelText: l10n.cancel,
    confirmText: l10n.signOut,
  );
  if (confirmed != true || !context.mounted) return;

  final notifier = ref.read(authNotifierProvider.notifier);
  var result = await notifier.signOut();
  if (result == SignOutResult.pendingChanges && context.mounted) {
    // Changes still waiting to go up (often right after a sign-in): send
    // them, then try once more instead of asking the user to.
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.signOutSyncingFirst),
        duration: const Duration(seconds: 30),
      ),
    );
    try {
      await ref
          .read(appSyncServiceProvider)
          .requestSync()
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      // The second attempt below says what is still in the way.
    }
    messenger.hideCurrentSnackBar();
    result = await notifier.signOut();
  }
  if (result == SignOutResult.pendingChanges ||
      result == SignOutResult.unsyncableChanges) {
    await _logBlockedSignOut(ref);
  }
  if (!context.mounted || result == SignOutResult.signedOut) return;

  if (result == SignOutResult.unsyncableChanges) {
    final count = await ref
        .read(localAccountDataCleanupProvider)
        .countUnsyncableOperations();
    if (!context.mounted) return;
    final confirmed = await _confirmDiscardUnsyncable(context, count);
    if (confirmed != true || !context.mounted) return;
    result = await notifier.signOut(discardUnsyncableChanges: true);
    if (!context.mounted || result == SignOutResult.signedOut) return;
  }

  final pending =
      result == SignOutResult.pendingChanges ||
      result == SignOutResult.unsyncableChanges;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        pending ? l10n.signOutPendingChanges : l10n.signOutCouldNotFinish,
      ),
      action: pending
          ? SnackBarAction(
              label: l10n.signOutSyncNow,
              onPressed: () => ref.read(appSyncServiceProvider).requestSync(),
            )
          : null,
    ),
  );
}

/// Says in the phone log what is still unsynced, so a stuck sign-out can be
/// traced on a release build.
Future<void> _logBlockedSignOut(WidgetRef ref) async {
  try {
    final summary = await describeUnsyncedAccountWork(
      ref.read(appDatabaseProvider),
    );
    debugPrint('[sign-out] blocked: $summary');
  } catch (error) {
    debugPrint('[sign-out] blocked: summary failed ($error)');
  }
}

Future<bool?> _confirmDiscardUnsyncable(BuildContext context, int count) {
  final l10n = AppLocalizations.of(context);
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.signOutUnsyncableTitle),
      content: Text(l10n.signOutUnsyncableBody(count)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.signOutUnsyncableCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          child: Text(l10n.signOutUnsyncableConfirm),
        ),
      ],
    ),
  );
}
