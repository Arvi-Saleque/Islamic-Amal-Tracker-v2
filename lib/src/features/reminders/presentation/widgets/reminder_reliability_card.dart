import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_reliability_service.dart';

class ReminderReliabilityCard extends ConsumerWidget {
  const ReminderReliabilityCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final statusAsync = ref.watch(reminderReliabilityStatusProvider);

    return statusAsync.when(
      loading: () => _ReliabilityShell(
        accent: tokens.infoColor,
        title: l10n.reminderReliabilityTitle,
        subtitle: l10n.reminderReliabilityChecking,
        icon: Icons.verified_user_outlined,
        onTap: null,
      ),
      error: (_, _) => _ReliabilityShell(
        accent: tokens.warningColor,
        title: l10n.reminderReliabilityTitle,
        subtitle: l10n.reminderReliabilityUnknown,
        icon: Icons.help_outline_rounded,
        onTap: () => showReminderReliabilitySheet(context, ref),
      ),
      data: (status) {
        final needsAttention = !status.isReady || status.attentionCount > 0;
        final accent = needsAttention
            ? tokens.warningColor
            : tokens.successColor;
        final subtitle = needsAttention
            ? '${status.attentionCount} ${l10n.reminderReliabilityItemsNeedAttention}'
            : l10n.reminderReliabilityAllReadyMessage;

        return _ReliabilityShell(
          accent: accent,
          title: l10n.reminderReliabilityTitle,
          subtitle: subtitle,
          icon: needsAttention
              ? Icons.report_problem_outlined
              : Icons.verified_rounded,
          statusLabel: needsAttention
              ? l10n.reminderReliabilityNeedsAttention
              : l10n.reminderReliabilityReady,
          onTap: () => showReminderReliabilitySheet(context, ref),
        );
      },
    );
  }
}

class ReminderReliabilitySetupPanel extends ConsumerWidget {
  const ReminderReliabilitySetupPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final statusAsync = ref.watch(reminderReliabilityStatusProvider);

    return statusAsync.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.primaryAccent),
      error: (_, _) => PremiumNoorCard(
        accent: tokens.warningColor,
        backgroundIcon: Icons.help_outline_rounded,
        showAccentRail: true,
        compact: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.reminderReliabilityUnknown,
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: () => ref
                  .read(reminderReliabilityStatusProvider.notifier)
                  .refresh(),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.strongAlarm_refresh),
            ),
          ],
        ),
      ),
      data: (status) => _ReliabilitySetupContent(status: status),
    );
  }
}

class _ReliabilityShell extends StatelessWidget {
  const _ReliabilityShell({
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.statusLabel,
  });

  final Color accent;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return PremiumNoorCard(
      accent: accent,
      backgroundIcon: icon,
      showAccentRail: true,
      compact: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: accent.withValues(alpha: 0.24)),
            ),
            child: Icon(icon, color: accent, size: 20),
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
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          if (statusLabel != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              statusLabel!,
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Icon(Icons.chevron_right_rounded, color: accent, size: 20),
          ],
        ],
      ),
    );
  }
}

class _ReliabilitySetupContent extends ConsumerWidget {
  const _ReliabilitySetupContent({required this.status});

  final ReminderReliabilityStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final needsAttention = !status.isReady || status.attentionCount > 0;
    final accent = needsAttention ? tokens.warningColor : tokens.successColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PremiumNoorCard(
          accent: accent,
          backgroundIcon: needsAttention
              ? Icons.report_problem_outlined
              : Icons.verified_rounded,
          showAccentRail: true,
          compact: true,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(
                needsAttention
                    ? Icons.report_problem_outlined
                    : Icons.verified_rounded,
                color: accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  needsAttention
                      ? l10n.reminderReliabilityNeedsAttention
                      : l10n.reminderReliabilityReady,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.strongAlarm_refresh,
                onPressed: () => ref
                    .read(reminderReliabilityStatusProvider.notifier)
                    .refresh(),
                icon: const Icon(Icons.refresh_rounded),
                color: tokens.primaryAccent,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _SetupSection(
          title: l10n.reminderBasicSetupTitle,
          description: l10n.reminderBasicSetupDescription,
          accent: tokens.primaryAccent,
          initiallyExpanded: true,
          children: [
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.notifications,
              ok: status.notificationsAllowed,
              action: ReminderReliabilityAction.requestNotifications,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.exactAlarm,
              ok: status.exactAlarmAllowed,
              action: ReminderReliabilityAction.openExactAlarmSettings,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.fullScreen,
              ok: status.fullScreenIntentLikelyAllowed,
              action: ReminderReliabilityAction.openFullScreenIntentSettings,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SetupSection(
          title: l10n.reminderAdvancedTroubleshootingTitle,
          description: l10n.reminderAdvancedTroubleshootingDescription,
          accent: tokens.infoColor,
          children: [
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.battery,
              ok: status.batteryOptimizationIgnored,
              action:
                  ReminderReliabilityAction.requestIgnoreBatteryOptimizations,
              recommended: true,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.background,
              ok: !_hasBackgroundIssue(status),
              action: status.canOpenManufacturerSettings
                  ? ReminderReliabilityAction.openManufacturerSettings
                  : ReminderReliabilityAction.openBatteryOptimizationSettings,
              recommended: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SetupSection(
          title: l10n.reminderAdvancedDiagnosticsTitle,
          description: l10n.reminderAdvancedDiagnosticsDescription,
          accent: tokens.settingsAccent,
          children: [
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.silentChannel,
              ok: status.silentChannel.isSilentHealthy,
              action: ReminderReliabilityAction.openSilentChannelSettings,
              channelHealth: status.silentChannel,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.gentleChannel,
              ok: status.gentleChannel.isHealthy,
              action: ReminderReliabilityAction.openGentleChannelSettings,
              channelHealth: status.gentleChannel,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.prayerChannel,
              ok: status.prayerChannel.isHealthy,
              action: ReminderReliabilityAction.openPrayerChannelSettings,
              channelHealth: status.prayerChannel,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.azkarChannel,
              ok: status.azkarChannel.isHealthy,
              action: ReminderReliabilityAction.openAzkarChannelSettings,
              channelHealth: status.azkarChannel,
              optional: !status.hasEnabledAzkarReminders,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.jamaahChannel,
              ok: status.jamaahChannel.isHealthy,
              action: ReminderReliabilityAction.openJamaahChannelSettings,
              channelHealth: status.jamaahChannel,
              optional: !status.hasEnabledJamaahReminders,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.strongChannel,
              ok: status.strongAlarmChannelEnabled,
              action: ReminderReliabilityAction.openStrongAlarmChannelSettings,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.strongAlarmFallbackChannel,
              ok: status.strongAlarmFallbackChannel.isHealthy,
              action: ReminderReliabilityAction
                  .openStrongAlarmFallbackChannelSettings,
              channelHealth: status.strongAlarmFallbackChannel,
            ),
            _ReliabilityRow(
              type: ReminderReliabilityIssueType.nativeBridge,
              ok: status.nativeAlarmBridgeAvailable,
              action: ReminderReliabilityAction.none,
            ),
            if (status.doNotDisturbMayBlock != null)
              _ReliabilityRow(
                type: ReminderReliabilityIssueType.doNotDisturb,
                ok: status.doNotDisturbMayBlock != true,
                action: ReminderReliabilityAction.openAppNotificationSettings,
                recommended: true,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _TestAlarmActions(),
      ],
    );
  }

  bool _hasBackgroundIssue(ReminderReliabilityStatus status) {
    return status.issues.any(
      (issue) => issue.type == ReminderReliabilityIssueType.background,
    );
  }
}

class _SetupSection extends StatelessWidget {
  const _SetupSection({
    required this.title,
    required this.description,
    required this.accent,
    required this.children,
    this.initiallyExpanded = false,
  });

  final String title;
  final String description;
  final Color accent;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.16)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          iconColor: accent,
          collapsedIconColor: tokens.textMuted,
          title: Text(
            title,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              description,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ),
          children: children,
        ),
      ),
    );
  }
}

Future<void> showReminderReliabilitySheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ReminderReliabilitySheet(),
  );
}

class _ReminderReliabilitySheet extends ConsumerWidget {
  const _ReminderReliabilitySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final statusAsync = ref.watch(reminderReliabilityStatusProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.panelRadius),
        ),
      ),
      child: statusAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.reminderReliabilityUnknown,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: () => ref
                    .read(reminderReliabilityStatusProvider.notifier)
                    .refresh(),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n.strongAlarm_refresh),
              ),
            ],
          ),
        ),
        data: (status) => _ReliabilitySheetContent(status: status),
      ),
    );
  }
}

class _ReliabilitySheetContent extends ConsumerWidget {
  const _ReliabilitySheetContent({required this.status});

  final ReminderReliabilityStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final needsAttention = !status.isReady || status.attentionCount > 0;
    final accent = needsAttention ? tokens.warningColor : tokens.successColor;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        Row(
          children: [
            Icon(
              needsAttention
                  ? Icons.report_problem_outlined
                  : Icons.verified_rounded,
              color: accent,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                needsAttention
                    ? l10n.reminderReliabilityNeedsAttention
                    : l10n.reminderReliabilityReady,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.strongAlarm_refresh,
              onPressed: () => ref
                  .read(reminderReliabilityStatusProvider.notifier)
                  .refresh(),
              icon: const Icon(Icons.refresh_rounded),
              color: tokens.primaryAccent,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.reminderReliabilityDescription,
          style: TextStyle(color: tokens.textSecondary, height: 1.35),
        ),
        const SizedBox(height: AppSpacing.lg),
        ..._buildRows(context, status),
        const SizedBox(height: AppSpacing.lg),
        _TestAlarmActions(),
      ],
    );
  }

  List<Widget> _buildRows(
    BuildContext context,
    ReminderReliabilityStatus status,
  ) {
    return [
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.notifications,
        ok: status.notificationsAllowed,
        action: ReminderReliabilityAction.requestNotifications,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.exactAlarm,
        ok: status.exactAlarmAllowed,
        action: ReminderReliabilityAction.openExactAlarmSettings,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.fullScreen,
        ok: status.fullScreenIntentLikelyAllowed,
        action: ReminderReliabilityAction.openFullScreenIntentSettings,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.strongChannel,
        ok: status.strongAlarmChannelEnabled,
        action: ReminderReliabilityAction.openStrongAlarmChannelSettings,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.strongAlarmFallbackChannel,
        ok: status.strongAlarmFallbackChannel.isHealthy,
        action:
            ReminderReliabilityAction.openStrongAlarmFallbackChannelSettings,
        channelHealth: status.strongAlarmFallbackChannel,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.gentleChannel,
        ok: status.gentleChannel.isHealthy,
        action: ReminderReliabilityAction.openGentleChannelSettings,
        channelHealth: status.gentleChannel,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.prayerChannel,
        ok: status.prayerChannel.isHealthy,
        action: ReminderReliabilityAction.openPrayerChannelSettings,
        channelHealth: status.prayerChannel,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.azkarChannel,
        ok: status.azkarChannel.isHealthy,
        action: ReminderReliabilityAction.openAzkarChannelSettings,
        channelHealth: status.azkarChannel,
        optional: !status.hasEnabledAzkarReminders,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.jamaahChannel,
        ok: status.jamaahChannel.isHealthy,
        action: ReminderReliabilityAction.openJamaahChannelSettings,
        channelHealth: status.jamaahChannel,
        optional: !status.hasEnabledJamaahReminders,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.silentChannel,
        ok: status.silentChannel.isSilentHealthy,
        action: ReminderReliabilityAction.openSilentChannelSettings,
        channelHealth: status.silentChannel,
      ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.battery,
        ok: status.batteryOptimizationIgnored,
        action: ReminderReliabilityAction.requestIgnoreBatteryOptimizations,
        recommended: true,
      ),
      if (status.doNotDisturbMayBlock != null)
        _ReliabilityRow(
          type: ReminderReliabilityIssueType.doNotDisturb,
          ok: status.doNotDisturbMayBlock != true,
          action: ReminderReliabilityAction.openAppNotificationSettings,
          recommended: true,
        ),
      _ReliabilityRow(
        type: ReminderReliabilityIssueType.nativeBridge,
        ok: status.nativeAlarmBridgeAvailable,
        action: ReminderReliabilityAction.none,
      ),
      if (_hasBackgroundIssue(status))
        _ReliabilityRow(
          type: ReminderReliabilityIssueType.background,
          ok: false,
          action: status.canOpenManufacturerSettings
              ? ReminderReliabilityAction.openManufacturerSettings
              : ReminderReliabilityAction.openBatteryOptimizationSettings,
          recommended: true,
        ),
    ];
  }

  bool _hasBackgroundIssue(ReminderReliabilityStatus status) {
    return status.issues.any(
      (issue) => issue.type == ReminderReliabilityIssueType.background,
    );
  }
}

class _ReliabilityRow extends ConsumerWidget {
  const _ReliabilityRow({
    required this.type,
    required this.ok,
    required this.action,
    this.recommended = false,
    this.channelHealth,
    this.optional = false,
  });

  final ReminderReliabilityIssueType type;
  final bool ok;
  final ReminderReliabilityAction action;
  final bool recommended;
  final ReminderChannelHealth? channelHealth;
  final bool optional;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final accent = ok
        ? tokens.successColor
        : (recommended || optional ? tokens.infoColor : tokens.warningColor);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: tokens.cardBackgroundSoft,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: accent.withValues(alpha: 0.18)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              ok ? Icons.check_circle_rounded : Icons.info_outline_rounded,
              color: accent,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _titleForIssue(l10n, type),
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _messageForIssue(
                      l10n,
                      type,
                      channelHealth,
                      optional: optional,
                    ),
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (!ok && action != ReminderReliabilityAction.none) ...[
              const SizedBox(width: AppSpacing.sm),
              TextButton(
                onPressed: () async {
                  await ref
                      .read(reminderReliabilityStatusProvider.notifier)
                      .openAction(action);
                },
                child: Text(_labelForAction(l10n, action)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TestAlarmActions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final result = await ref
                .read(reminderReliabilityStatusProvider.notifier)
                .showSilentTest(
                  title: l10n.testSilentReminder,
                  body: l10n.testSilentReminderBody,
                );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  !result.primaryDeliveryOk
                      ? l10n.reminderReliabilityTestFailed
                      : result.hasExactAlarmDelayWarning
                      ? l10n.reminderReliabilityExactAlarmTestDelayWarning
                      : result.hasLockScreenWakeWarning
                      ? l10n.reminderReliabilityWakeHelperWarning
                      : l10n.testSilentReminderScheduled,
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          icon: const Icon(Icons.notifications_off_rounded),
          label: Text(l10n.testSilentReminder),
          style: OutlinedButton.styleFrom(
            foregroundColor: tokens.textSecondary,
            side: BorderSide(color: tokens.borderColor.withValues(alpha: 0.3)),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: () async {
            final result = await ref
                .read(reminderReliabilityStatusProvider.notifier)
                .showGentleTest(
                  title: l10n.testGentleReminder,
                  body: l10n.testGentleReminderBody,
                );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  !result.primaryDeliveryOk
                      ? l10n.reminderReliabilityTestFailed
                      : result.hasExactAlarmDelayWarning
                      ? l10n.reminderReliabilityExactAlarmTestDelayWarning
                      : result.hasLockScreenWakeWarning
                      ? l10n.reminderReliabilityWakeHelperWarning
                      : l10n.testGentleReminderScheduled,
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          icon: const Icon(Icons.notifications_active_rounded),
          label: Text(l10n.testGentleReminder),
          style: OutlinedButton.styleFrom(
            foregroundColor: tokens.primaryAccent,
            side: BorderSide(
              color: tokens.primaryAccent.withValues(alpha: 0.5),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        FilledButton.icon(
          onPressed: () async {
            final success = await ref
                .read(reminderReliabilityStatusProvider.notifier)
                .scheduleTestAlarm(
                  title: l10n.reminderReliabilityTestTitle,
                  body: l10n.reminderReliabilityTestBody,
                  dismissLabel: l10n.dismissAction,
                  snoozeLabel: l10n.snoozeAction,
                );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  success
                      ? l10n.reminderReliabilityTestScheduled
                      : l10n.reminderReliabilityTestFailed,
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          icon: const Icon(Icons.alarm_add_rounded),
          label: Text(l10n.reminderReliabilityTestAlarm),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.dangerColor,
            foregroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: () async {
            final success = await ref
                .read(reminderReliabilityStatusProvider.notifier)
                .cancelTestAlarm();
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  success
                      ? l10n.reminderReliabilityTestCancelled
                      : l10n.reminderReliabilityTestCancelFailed,
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          icon: const Icon(Icons.alarm_off_rounded),
          label: Text(l10n.reminderReliabilityCancelTestAlarm),
          style: OutlinedButton.styleFrom(foregroundColor: tokens.textPrimary),
        ),
      ],
    );
  }
}

String _titleForIssue(
  AppLocalizations l10n,
  ReminderReliabilityIssueType type,
) {
  return switch (type) {
    ReminderReliabilityIssueType.notifications =>
      l10n.reminderReliabilityNotificationsTitle,
    ReminderReliabilityIssueType.exactAlarm =>
      l10n.reminderReliabilityExactAlarmTitle,
    ReminderReliabilityIssueType.battery =>
      l10n.reminderReliabilityBatteryTitle,
    ReminderReliabilityIssueType.fullScreen =>
      l10n.reminderReliabilityFullScreenTitle,
    ReminderReliabilityIssueType.strongChannel =>
      l10n.reminderReliabilityStrongChannelTitle,
    ReminderReliabilityIssueType.strongAlarmFallbackChannel =>
      l10n.reminderReliabilityStrongAlarmFallbackChannelTitle,
    ReminderReliabilityIssueType.gentleChannel =>
      l10n.reminderReliabilityGentleChannelTitle,
    ReminderReliabilityIssueType.prayerChannel =>
      l10n.reminderReliabilityPrayerChannelTitle,
    ReminderReliabilityIssueType.azkarChannel =>
      l10n.reminderReliabilityAzkarChannelTitle,
    ReminderReliabilityIssueType.jamaahChannel =>
      l10n.reminderReliabilityJamaahChannelTitle,
    ReminderReliabilityIssueType.silentChannel =>
      l10n.reminderReliabilitySilentChannelTitle,
    ReminderReliabilityIssueType.background =>
      l10n.reminderReliabilityBackgroundTitle,
    ReminderReliabilityIssueType.doNotDisturb =>
      l10n.reminderReliabilityDoNotDisturbTitle,
    ReminderReliabilityIssueType.nativeBridge =>
      l10n.reminderReliabilityNativeBridgeTitle,
  };
}

String _messageForIssue(
  AppLocalizations l10n,
  ReminderReliabilityIssueType type,
  ReminderChannelHealth? channelHealth, {
  bool optional = false,
}) {
  final baseMessage = switch (type) {
    ReminderReliabilityIssueType.notifications =>
      l10n.reminderReliabilityNotificationsMessage,
    ReminderReliabilityIssueType.exactAlarm =>
      l10n.reminderReliabilityExactAlarmMessage,
    ReminderReliabilityIssueType.battery =>
      l10n.reminderReliabilityBatteryMessage,
    ReminderReliabilityIssueType.fullScreen =>
      l10n.reminderReliabilityFullScreenMessage,
    ReminderReliabilityIssueType.strongChannel =>
      l10n.reminderReliabilityStrongChannelMessage,
    ReminderReliabilityIssueType.strongAlarmFallbackChannel =>
      l10n.reminderReliabilityStrongAlarmFallbackChannelMessage,
    ReminderReliabilityIssueType.gentleChannel =>
      l10n.reminderReliabilityGentleChannelMessage,
    ReminderReliabilityIssueType.prayerChannel =>
      l10n.reminderReliabilityPrayerChannelMessage,
    ReminderReliabilityIssueType.azkarChannel =>
      l10n.reminderReliabilityAzkarChannelMessage,
    ReminderReliabilityIssueType.jamaahChannel =>
      l10n.reminderReliabilityJamaahChannelMessage,
    ReminderReliabilityIssueType.silentChannel =>
      l10n.reminderReliabilitySilentChannelMessage,
    ReminderReliabilityIssueType.background =>
      l10n.reminderReliabilityBackgroundMessage,
    ReminderReliabilityIssueType.doNotDisturb =>
      l10n.reminderReliabilityDoNotDisturbMessage,
    ReminderReliabilityIssueType.nativeBridge =>
      l10n.reminderReliabilityNativeBridgeMessage,
  };

  if (channelHealth == null ||
      (type == ReminderReliabilityIssueType.silentChannel
          ? channelHealth.isSilentHealthy
          : channelHealth.isHealthy)) {
    return baseMessage;
  }
  if (type == ReminderReliabilityIssueType.silentChannel) {
    final problems = [
      if (!channelHealth.exists) l10n.reminderReliabilityChannelMissing,
      if (!channelHealth.importanceOk)
        l10n.reminderReliabilityChannelImportanceLow,
      if (channelHealth.hasSound)
        l10n.reminderReliabilitySilentChannelSoundEnabled,
      if (!channelHealth.vibrationOk)
        l10n.reminderReliabilityChannelVibrationDisabled,
    ];
    return '$baseMessage ${problems.join(' ')}';
  }
  final problems = [
    if (!channelHealth.exists) l10n.reminderReliabilityChannelMissing,
    if (!channelHealth.importanceOk)
      l10n.reminderReliabilityChannelImportanceLow,
    if (!channelHealth.hasSound) l10n.reminderReliabilityChannelSoundMissing,
    if (!channelHealth.vibrationOk)
      l10n.reminderReliabilityChannelVibrationDisabled,
  ];
  final optionalMessage = optional
      ? ' ${l10n.reminderReliabilityOptionalChannelMessage}'
      : '';
  return '$baseMessage ${problems.join(' ')}$optionalMessage';
}

String _labelForAction(
  AppLocalizations l10n,
  ReminderReliabilityAction action,
) {
  return switch (action) {
    ReminderReliabilityAction.requestNotifications =>
      l10n.reminderReliabilityRequestPermission,
    ReminderReliabilityAction.openExactAlarmSettings ||
    ReminderReliabilityAction.openBatteryOptimizationSettings ||
    ReminderReliabilityAction.requestIgnoreBatteryOptimizations ||
    ReminderReliabilityAction.openFullScreenIntentSettings ||
    ReminderReliabilityAction.openStrongAlarmChannelSettings ||
    ReminderReliabilityAction.openStrongAlarmFallbackChannelSettings ||
    ReminderReliabilityAction.openGentleChannelSettings ||
    ReminderReliabilityAction.openPrayerChannelSettings ||
    ReminderReliabilityAction.openAzkarChannelSettings ||
    ReminderReliabilityAction.openJamaahChannelSettings ||
    ReminderReliabilityAction.openSilentChannelSettings ||
    ReminderReliabilityAction.openManufacturerSettings ||
    ReminderReliabilityAction.openAppNotificationSettings =>
      l10n.reminderReliabilityOpenSettings,
    ReminderReliabilityAction.none => '',
  };
}
