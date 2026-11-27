import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_tokens.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/utils/app_links.dart';

// Provider to manage tutorial card visibility
final homeTutorialCardDismissedProvider =
    NotifierProvider<HomeTutorialCardNotifier, bool>(
      HomeTutorialCardNotifier.new,
    );

class HomeTutorialCardNotifier extends Notifier<bool> {
  @override
  bool build() {
    _loadState();
    return true; // initially true (hidden) until loaded
  }

  // The card points at the web guide since 2.3.1 (2026-11-24): a new key,
  // so people who closed the old tutorial card see it once too.
  static const _key = 'home_web_guide_card_dismissed';

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_key) ?? false;
  }

  Future<void> dismiss() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
    state = true;
  }
}

class HomePermissionAlertCard extends ConsumerWidget {
  const HomePermissionAlertCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasNotificationPermission = ref.watch(notificationPermissionProvider);
    final hasExactAlarmPermission = ref.watch(exactAlarmPermissionProvider);
    final hasFullScreenIntentPermission = ref.watch(
      fullScreenIntentPermissionProvider,
    );

    // Show card if ANY of the 3 basic permissions is NOT granted (off)
    final allGranted =
        hasNotificationPermission &&
        hasExactAlarmPermission &&
        hasFullScreenIntentPermission;

    if (allGranted) return const SizedBox.shrink();

    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.notifications_off_rounded,
            color: colorScheme.error,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.homeNotificationPermissionTitle,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                Text(
                  l10n.homeNotificationPermissionDesc,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              backgroundColor: colorScheme.error,
              foregroundColor: tokens.textInverse,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.pillRadius),
              ),
            ),
            onPressed: () {
              context.push('/reminders?tab=setup');
            },
            child: Text(
              l10n.homeNotificationPermissionEnable,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

/// When the sign-in card may show again ("later" hides it for 14 days).
final homeSignInCardHiddenProvider =
    NotifierProvider<HomeSignInCardNotifier, bool>(HomeSignInCardNotifier.new);

class HomeSignInCardNotifier extends Notifier<bool> {
  static const _key = 'home_sign_in_card_hidden_until';
  static const hideFor = Duration(days: 14);

  @override
  bool build() {
    _loadState();
    return true; // hidden until loaded
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt(_key) ?? 0;
    state = DateTime.now().millisecondsSinceEpoch < until;
  }

  Future<void> later() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _key,
      DateTime.now().add(hideFor).millisecondsSinceEpoch,
    );
    state = true;
  }
}

/// For people not signed in: their record lives only on this phone
/// (2026-11-27). Gone once they sign in.
class HomeSignInAlertCard extends ConsumerWidget {
  const HomeSignInAlertCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedOut = ref.watch(authNotifierProvider) is AuthUnauthenticated;
    final hidden = ref.watch(homeSignInCardHiddenProvider);
    if (!signedOut || hidden) return const SizedBox.shrink();

    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.primaryAccent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.primaryAccent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_done_outlined,
            color: tokens.primaryAccent,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.homeSignInTitle,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                Text(
                  l10n.homeSignInDesc,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              backgroundColor: tokens.primaryAccent,
              foregroundColor: tokens.textInverse,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.pillRadius),
              ),
            ),
            onPressed: () => context.push('/auth/signin'),
            child: Text(
              l10n.homeSignInAction,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            tooltip: l10n.homeWebGuideLater,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: tokens.textSecondary,
            ),
            onPressed: () =>
                ref.read(homeSignInCardHiddenProvider.notifier).later(),
          ),
        ],
      ),
    );
  }
}

class HomeTutorialAlertCard extends ConsumerWidget {
  const HomeTutorialAlertCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDismissed = ref.watch(homeTutorialCardDismissedProvider);
    if (isDismissed) return const SizedBox.shrink();

    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.primaryAccent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.primaryAccent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.menu_book_rounded, color: tokens.primaryAccent, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.homeWebGuideTitle,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                Text(
                  l10n.homeWebGuideDesc,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              backgroundColor: tokens.primaryAccent,
              foregroundColor: tokens.textInverse,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.pillRadius),
              ),
            ),
            // Shown once: opening the guide also puts the card away (it
            // stays in Settings, the App guide and the FAQ).
            onPressed: () {
              unawaited(openWebGuide(context));
              ref.read(homeTutorialCardDismissedProvider.notifier).dismiss();
            },
            child: Text(
              l10n.homeWebGuideOpen,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            tooltip: l10n.homeWebGuideLater,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: tokens.textSecondary,
            ),
            onPressed: () {
              ref.read(homeTutorialCardDismissedProvider.notifier).dismiss();
            },
          ),
        ],
      ),
    );
  }
}
