import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';

import '../../core/localization/generated/app_localizations.dart';

bool _askedThisRun = false;

/// When Google Play has a newer version, asks once per app run to update
/// and starts Play's own update screen (the owner, 2026-12-11: users who
/// keep the app on for a challenge may never open the Play Store). Quiet
/// on iOS, in debug builds, for installs not from Play, and on any error.
/// Returns whether the question was shown.
Future<bool> maybePromptAppUpdate(BuildContext context) async {
  if (_askedThisRun || kIsWeb || kDebugMode || !Platform.isAndroid) {
    return false;
  }
  _askedThisRun = true;
  try {
    final info = await InAppUpdate.checkForUpdate();
    if (info.updateAvailability != UpdateAvailability.updateAvailable) {
      return false;
    }
    if (!info.immediateUpdateAllowed && !info.flexibleUpdateAllowed) {
      return false;
    }
    if (!context.mounted) return false;
    final l10n = AppLocalizations.of(context);
    final update = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.system_update_rounded),
        title: Text(l10n.appUpdateTitle),
        content: Text(l10n.appUpdateBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.appUpdateLater),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.appUpdateNow),
          ),
        ],
      ),
    );
    if (update != true) return true;
    if (info.immediateUpdateAllowed) {
      await InAppUpdate.performImmediateUpdate();
    } else {
      final result = await InAppUpdate.startFlexibleUpdate();
      if (result == AppUpdateResult.success) {
        await InAppUpdate.completeFlexibleUpdate();
      }
    }
    return true;
  } catch (_) {
    return false;
  }
}
