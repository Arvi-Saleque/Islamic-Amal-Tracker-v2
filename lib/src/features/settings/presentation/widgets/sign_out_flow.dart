import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/application/auth_notifier.dart';
import '../../../../../core/auth/data/local_account_data_cleanup_service.dart';
import '../../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/localization/generated/app_localizations.dart';

/// Signs out and tells the user what is in the way when it can't.
///
/// When the only unsynced work is changes the server keeps refusing, they
/// would block the sign-out forever, so the user is asked whether to sign
/// out anyway and drop them.
Future<void> runSignOutFlow(BuildContext context, WidgetRef ref) async {
  final notifier = ref.read(authNotifierProvider.notifier);
  var result = await notifier.signOut();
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

  final l10n = AppLocalizations.of(context);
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
