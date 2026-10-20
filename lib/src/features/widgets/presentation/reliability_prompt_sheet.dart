import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../reminders/data/reminder_reliability_service.dart';
import '../application/reliability_prompt.dart';

enum ReliabilityPromptResult { done, later, neverAgain }

/// Asks for the settings that keep the prayer widget and prayer reminders on
/// time while the app is closed: exact alarms, no battery restriction and,
/// on brands that need it, auto-start.
///
/// From the automatic prompt, closing without finishing counts as "Later".
/// From Settings ([fromSettings]) closing changes nothing.
Future<void> showReliabilityPromptSheet(
  BuildContext context,
  WidgetRef ref, {
  bool fromSettings = false,
}) async {
  final store = ref.read(reliabilityPromptStoreProvider);
  final result = await showModalBottomSheet<ReliabilityPromptResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ReliabilityPromptSheet(fromSettings: fromSettings),
  );
  if (fromSettings) return;
  switch (result) {
    case ReliabilityPromptResult.done:
      break;
    case ReliabilityPromptResult.neverAgain:
      await store.neverAgain();
    case ReliabilityPromptResult.later:
    case null:
      await store.snooze(DateTime.now());
  }
}

class ReliabilityPromptSheet extends ConsumerStatefulWidget {
  const ReliabilityPromptSheet({super.key, this.fromSettings = false});

  final bool fromSettings;

  @override
  ConsumerState<ReliabilityPromptSheet> createState() =>
      _ReliabilityPromptSheetState();
}

class _ReliabilityPromptSheetState
    extends ConsumerState<ReliabilityPromptSheet> {
  late bool _autoStartAcknowledged = ref
      .read(reliabilityPromptStoreProvider)
      .read()
      .autoStartAcknowledged;

  Future<void> _open(ReminderReliabilityAction action) {
    return ref
        .read(reminderReliabilityStatusProvider.notifier)
        .openAction(action);
  }

  Future<void> _acknowledgeAutoStart({required bool canOpen}) async {
    if (canOpen) {
      await _open(ReminderReliabilityAction.openManufacturerSettings);
    }
    await ref.read(reliabilityPromptStoreProvider).acknowledgeAutoStart();
    if (mounted) setState(() => _autoStartAcknowledged = true);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(reminderReliabilityStatusProvider).asData?.value;

    final exactOk = status?.exactAlarmAllowed ?? false;
    final batteryOk = status?.batteryOptimizationIgnored ?? false;
    final fullScreenOk = status?.fullScreenIntentLikelyAllowed ?? true;
    final manufacturer = status?.manufacturer;
    final showAutoStart = isAggressiveBatteryBrand(manufacturer);
    final canOpenAutoStart = status?.canOpenManufacturerSettings ?? false;
    final allDone =
        status != null &&
        exactOk &&
        batteryOk &&
        fullScreenOk &&
        (!showAutoStart || _autoStartAcknowledged);

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.cardRadius * 1.5),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.textMuted.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  color: tokens.primaryAccent,
                  size: 26,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.reliabilityPromptTitle,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.reliabilityPromptBody,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (status == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              _StepRow(
                key: const ValueKey('reliability.exact'),
                icon: Icons.alarm_on_rounded,
                title: l10n.reliabilityPromptExactTitle,
                description: l10n.reliabilityPromptExactDesc,
                done: exactOk,
                actionLabel: l10n.reliabilityPromptEnable,
                onAction: () =>
                    _open(ReminderReliabilityAction.openExactAlarmSettings),
              ),
              _StepRow(
                key: const ValueKey('reliability.battery'),
                icon: Icons.battery_charging_full_rounded,
                title: l10n.reliabilityPromptBatteryTitle,
                description: l10n.reliabilityPromptBatteryDesc,
                done: batteryOk,
                actionLabel: l10n.reliabilityPromptAllow,
                onAction: () => _open(
                  ReminderReliabilityAction.requestIgnoreBatteryOptimizations,
                ),
              ),
              if (!fullScreenOk)
                _StepRow(
                  key: const ValueKey('reliability.fullscreen'),
                  icon: Icons.fullscreen_rounded,
                  title: l10n.reliabilityPromptFullScreenTitle,
                  description: l10n.reliabilityPromptFullScreenDesc,
                  done: false,
                  actionLabel: l10n.reliabilityPromptAllow,
                  onAction: () => _open(
                    ReminderReliabilityAction.openFullScreenIntentSettings,
                  ),
                ),
              if (showAutoStart)
                _StepRow(
                  key: const ValueKey('reliability.autostart'),
                  icon: Icons.rocket_launch_rounded,
                  title: l10n.reliabilityPromptAutoStartTitle,
                  description: l10n.reliabilityPromptAutoStartDesc(
                    _brandName(manufacturer!),
                  ),
                  done: _autoStartAcknowledged,
                  actionLabel: canOpenAutoStart
                      ? l10n.reliabilityPromptOpen
                      : l10n.reliabilityPromptDoneIt,
                  onAction: () =>
                      _acknowledgeAutoStart(canOpen: canOpenAutoStart),
                ),
            ],
            const SizedBox(height: AppSpacing.md),
            if (allDone || widget.fromSettings)
              FilledButton(
                key: const ValueKey('reliability.close'),
                onPressed: () =>
                    Navigator.of(context).pop(ReliabilityPromptResult.done),
                child: Text(
                  allDone
                      ? l10n.reliabilityPromptAllSet
                      : l10n.reliabilityPromptClose,
                ),
              )
            else
              Row(
                children: [
                  TextButton(
                    key: const ValueKey('reliability.never'),
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(ReliabilityPromptResult.neverAgain),
                    child: Text(
                      l10n.reliabilityPromptNeverAgain,
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  ),
                  const Spacer(),
                  OutlinedButton(
                    key: const ValueKey('reliability.later'),
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(ReliabilityPromptResult.later),
                    child: Text(l10n.reliabilityPromptLater),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static String _brandName(String manufacturer) {
    final trimmed = manufacturer.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.done,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool done;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = done ? tokens.successColor : tokens.warningColor;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (done)
            Icon(Icons.check_circle_rounded, color: tokens.successColor)
          else
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: onAction,
              child: Text(actionLabel),
            ),
        ],
      ),
    );
  }
}
