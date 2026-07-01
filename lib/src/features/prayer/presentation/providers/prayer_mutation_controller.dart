import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/generated/app_localizations.dart';

final prayerMutationControllerProvider =
    NotifierProvider<PrayerMutationController, Set<String>>(
      PrayerMutationController.new,
    );

class PrayerMutationController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  Future<bool> runMutation({
    required BuildContext context,
    required String key,
    required Future<void> Function() action,
  }) async {
    if (state.contains(key)) return false;

    state = {...state, key};

    try {
      await action();
      return true;
    } catch (_) {
      if (context.mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.failedToSavePrayer),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    } finally {
      state = {...state}..remove(key);
    }
  }
}
