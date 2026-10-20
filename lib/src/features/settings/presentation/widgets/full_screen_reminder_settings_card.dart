import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../reminders/data/reminder_notification_service.dart';
import '../../../reminders/data/reminder_reliability_service.dart';
import 'settings_section_card.dart';

/// Whether Silent/Gentle full-screen reminders turn the screen on.
final fullScreenWakeScreenProvider = FutureProvider.autoDispose<bool>((ref) {
  return ref.read(reminderNotificationServiceProvider).getFullScreenWakeScreen();
});

/// Lets the user pick how full-screen reminders appear on the lock screen
/// (screen turns on, or waits until the user turns it on) and try it.
class FullScreenReminderSettingsCard extends ConsumerWidget {
  const FullScreenReminderSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final wakeScreen = ref.watch(fullScreenWakeScreenProvider).asData?.value;
    final status = ref.watch(reminderReliabilityStatusProvider).asData?.value;
    final permissionOk = status?.fullScreenIntentLikelyAllowed ?? true;

    Future<void> setWake(bool value) async {
      await ref
          .read(reminderNotificationServiceProvider)
          .setFullScreenWakeScreen(value);
      ref.invalidate(fullScreenWakeScreenProvider);
    }

    Widget option({
      required bool value,
      required String title,
      required String description,
      required IconData icon,
    }) {
      final selected = wakeScreen == value;
      return InkWell(
        key: ValueKey('full-screen-wake-$value'),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        onTap: wakeScreen == null ? null : () => setWake(value),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: selected
                ? tokens.primaryAccent.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: selected
                  ? tokens.primaryAccent.withValues(alpha: 0.6)
                  : tokens.borderColor.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: selected ? tokens.primaryAccent : tokens.textMuted,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? tokens.primaryAccent : tokens.textMuted,
              ),
            ],
          ),
        ),
      );
    }

    Future<void> runPreview() async {
      final shown = await ref
          .read(reminderNotificationServiceProvider)
          .previewFullScreenReminder(
            title: l10n.fullScreenTestReminderTitle,
            body: l10n.fullScreenTestReminderBody,
            mode: DeliveryMode.gentleFullScreen,
          );
      if (!context.mounted || shown) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.reminderFullScreenPreviewFailed)),
      );
    }

    Future<void> runLockScreenTest() async {
      final scheduled = await ref
          .read(reminderNotificationServiceProvider)
          .showFullScreenPreview(
            title: l10n.fullScreenTestReminderTitle,
            body: l10n.fullScreenTestReminderBody,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            scheduled
                ? l10n.reminderFullScreenTestScheduled
                : l10n.reminderFullScreenTestFailed,
          ),
        ),
      );
    }

    return SettingsSectionCard(
      title: l10n.fullScreenReminderSettingsTitle,
      description: l10n.fullScreenReminderSettingsSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          option(
            value: true,
            title: l10n.fullScreenWakeScreenOnTitle,
            description: l10n.fullScreenWakeScreenOnDesc,
            icon: Icons.light_mode_rounded,
          ),
          const SizedBox(height: AppSpacing.sm),
          option(
            value: false,
            title: l10n.fullScreenWakeScreenOffTitle,
            description: l10n.fullScreenWakeScreenOffDesc,
            icon: Icons.screen_lock_portrait_rounded,
          ),
          if (!permissionOk) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: tokens.warningColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(tokens.cardRadius),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: tokens.warningColor),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.fullScreenPermissionOff,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(reminderReliabilityStatusProvider.notifier)
                        .openAction(
                          ReminderReliabilityAction
                              .openFullScreenIntentSettings,
                        ),
                    child: Text(l10n.fullScreenPermissionOpenSettings),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            key: const ValueKey('full-screen-preview'),
            onPressed: runPreview,
            icon: const Icon(Icons.visibility_rounded, size: 18),
            label: Text(l10n.reminderFullScreenPreviewButton),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton.icon(
            key: const ValueKey('full-screen-lock-test'),
            onPressed: runLockScreenTest,
            icon: const Icon(Icons.lock_clock_rounded, size: 18),
            label: Text(l10n.reminderFullScreenTestButton),
          ),
        ],
      ),
    );
  }
}
