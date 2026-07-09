import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_reliability_service.dart';
import '../settings/device_alarm_settings_card.dart';
import 'reminders_showcase.dart';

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
  const ReminderReliabilitySetupPanel({super.key, this.onPreviousTab});

  final VoidCallback? onPreviousTab;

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
      data: (status) => _ReliabilitySetupContent(
        status: status,
        onPreviousTab: onPreviousTab,
      ),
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
  const _ReliabilitySetupContent({required this.status, this.onPreviousTab});

  final ReminderReliabilityStatus status;
  final VoidCallback? onPreviousTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final needsAttention = !status.isReady || status.attentionCount > 0;
    final accent = needsAttention ? tokens.dangerColor : tokens.success;
    final bgColor = needsAttention
        ? accent.withValues(alpha: 0.05)
        : tokens.success.withValues(alpha: 0.05);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.lg,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(
              tokens.cardRadius + 8,
            ), // Extra rounded
            border: Border.all(color: accent.withValues(alpha: 0.1)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    needsAttention ? Icons.error_rounded : Icons.check_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      needsAttention
                          ? l10n.reminderReliabilityNeedsAttention
                          : l10n.reminderReliabilityReady,
                      style: TextStyle(
                        color: tokens.textPrimary, // Almost black
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.reminderReliabilityDescription,
                      style: TextStyle(
                        color: tokens.textPrimary.withValues(alpha: 0.7),
                        fontSize: 12,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => ref
                    .read(reminderReliabilityStatusProvider.notifier)
                    .refresh(),
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 16,
                  color: tokens.textSecondary,
                ),
                label: Text(
                  l10n.strongAlarm_refresh,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  side: BorderSide(
                    color: tokens.borderColor.withValues(alpha: 0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.pillRadius),
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ReliabilityGroupedSections(
          status: status,
          onPreviousTab: onPreviousTab,
        ),
      ],
    );
  }
}

class _ReliabilityGroupedSections extends ConsumerWidget {
  const _ReliabilityGroupedSections({required this.status, this.onPreviousTab});

  final ReminderReliabilityStatus status;
  final VoidCallback? onPreviousTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RemindersShowcase.buildPermissionsTarget(
          context: context,
          onPrevious: onPreviousTab,
          child: _SettingsSectionContainer(
            title: l10n.basicSetup,
            children: [
              _ModernReliabilityRow(
                type: ReminderReliabilityIssueType.notifications,
                ok: status.notificationsAllowed,
                action: ReminderReliabilityAction.requestNotifications,
                icon: Icons.notifications_rounded,
                iconColor: tokens.warningColor,
              ),
              _ModernReliabilityRow(
                type: ReminderReliabilityIssueType.exactAlarm,
                ok: status.exactAlarmAllowed,
                action: ReminderReliabilityAction.openExactAlarmSettings,
                icon: Icons.access_time_rounded,
                iconColor: tokens.warningColor,
              ),

              _ModernReliabilityRow(
                type: ReminderReliabilityIssueType.fullScreen,
                ok: status.fullScreenIntentLikelyAllowed,
                action: ReminderReliabilityAction.openFullScreenIntentSettings,
                icon: Icons.smartphone_rounded,
                iconColor: tokens.warningColor,
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        RemindersShowcase.buildTestDeliveryTarget(
          context: context,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SettingsSectionContainer(
                title: l10n.reminderAdvancedTroubleshootingTitle,
                children: [
                  if (status.manufacturer != null &&
                      status.manufacturer!.isNotEmpty)
                    DeviceAlarmSettingsCard(manufacturer: status.manufacturer!)
                  else
                    _ModernReliabilityRow(
                      type: ReminderReliabilityIssueType.battery,
                      ok: status.batteryOptimizationIgnored,
                      action:
                          ReminderReliabilityAction.openManufacturerSettings,
                      icon: Icons.autorenew_rounded,
                      iconColor: tokens.infoColor,
                      isLast: true,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Container(
                    width: 3,
                    height: 18,
                    decoration: BoxDecoration(
                      color: tokens.settingsAccent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    l10n.testReminderDelivery,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.testReminderDesc,
                style: TextStyle(color: tokens.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: AppSpacing.md),
              _TestReminderDeliveryGrid(status: status),
            ],
          ),
        ),
      ],
    );
  }
}

bool _hasBackgroundIssue(ReminderReliabilityStatus status) {
  return status.issues.any(
    (issue) => issue.type == ReminderReliabilityIssueType.background,
  );
}

class _SetupSection extends StatelessWidget {
  const _SetupSection({
    required this.title,
    required this.description,
    required this.accent,
    required this.children,
  });

  final String title;
  final String description;
  final Color accent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(tokens.cardRadius);
    return Material(
      color: tokens.cardBackground,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: accent.withValues(alpha: 0.16)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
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
        _ReliabilityGroupedSections(status: status),
      ],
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
    this.compact = false,
    this.customTitle,
    this.customMessage,
  });

  final ReminderReliabilityIssueType type;
  final bool ok;
  final ReminderReliabilityAction action;
  final bool recommended;
  final ReminderChannelHealth? channelHealth;
  final bool optional;
  final bool compact;
  final String? customTitle;
  final String? customMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final accent = ok
        ? tokens.successColor
        : (recommended || optional ? tokens.infoColor : tokens.warningColor);

    return Padding(
      padding: EdgeInsets.only(bottom: compact ? AppSpacing.xs : AppSpacing.sm),
      child: Container(
        padding: EdgeInsets.all(compact ? AppSpacing.sm : AppSpacing.md),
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
              size: compact ? 18 : 20,
            ),
            SizedBox(width: compact ? AppSpacing.sm : AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customTitle ?? _titleForIssue(l10n, type),
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 2),
                    Text(
                      customMessage ??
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

class _TestReminderDeliveryGrid extends ConsumerWidget {
  const _TestReminderDeliveryGrid({required this.status});
  final ReminderReliabilityStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildTestCard(
                context,
                icon: Icons.notifications_off_rounded,
                iconColor: tokens.textSecondary,
                title: l10n.silentTest,
                subtitle: l10n.notificationOnly,
                buttonLabel: "Test",
                isSolid: false,
                buttonColor: tokens.textPrimary,
                onTap: () async {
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
                            : l10n.testSilentReminderScheduled,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _buildTestCard(
                context,
                icon: Icons.notifications_active_rounded,
                iconColor: tokens.primaryAccent,
                title: l10n.gentleTest,
                subtitle: l10n.soundVibration,
                buttonLabel: "Test",
                isSolid: false,
                buttonColor: tokens.primaryAccent,
                onTap: () async {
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
                            : l10n.testGentleReminderScheduled,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex:
                  1, // Actually make it fit better if needed, but flex 1 is fine
              child: _buildTestCard(
                context,
                icon: Icons.alarm_add_rounded,
                iconColor: tokens.dangerColor,
                title: l10n.strongAlarmTest,
                subtitle: l10n.fullScreenAlarm30s,
                buttonLabel: "Test Strong Alarm",
                isSolid: true,
                buttonColor: tokens.dangerColor,
                onTap: () async {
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
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _buildTestCard(
                context,
                icon: Icons.stop_rounded,
                iconColor: tokens.textSecondary,
                title: l10n.cancelTest,
                subtitle: l10n.stopAnyTestAlarm,
                buttonLabel: "Cancel",
                isSolid: false,
                buttonColor: tokens.textPrimary,
                bgOverride: tokens.textMuted.withValues(alpha: 0.1),
                onTap: () async {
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
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTestCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required bool isSolid,
    required Color buttonColor,
    required VoidCallback onTap,
    Color? bgOverride,
  }) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bgOverride ?? iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 9,
              height: 1.2,
            ),
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: isSolid
                ? FilledButton(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                : OutlinedButton(
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: buttonColor,
                      side: BorderSide(
                        color: buttonColor.withValues(alpha: 0.3),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionContainer extends StatelessWidget {
  const _SettingsSectionContainer({
    required this.title,
    required this.children,
  });
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 18,
              decoration: BoxDecoration(
                color: tokens.settingsAccent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              title,
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: tokens.borderColor.withValues(alpha: 0.1),
            ),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _ModernReliabilityRow extends ConsumerWidget {
  const _ModernReliabilityRow({
    required this.type,
    required this.ok,
    required this.action,
    required this.icon,
    required this.iconColor,
    this.isLast = false,
    this.customTitle,
    this.customMessage,
    this.customActionLabel,
  });

  final ReminderReliabilityIssueType type;
  final bool ok;
  final ReminderReliabilityAction action;
  final IconData icon;
  final Color iconColor;
  final bool isLast;
  final String? customTitle;
  final String? customMessage;
  final String? customActionLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return InkWell(
      onTap: (!ok && action != ReminderReliabilityAction.none)
          ? () async {
              await ref
                  .read(reminderReliabilityStatusProvider.notifier)
                  .openAction(action);
            }
          : null,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(
                  bottom: BorderSide(
                    color: tokens.borderColor.withValues(alpha: 0.1),
                  ),
                ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customTitle ?? _titleForIssue(l10n, type),
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    customMessage ?? _messageForIssue(l10n, type, null),
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (ok)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tokens.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(tokens.pillRadius),
                ),
                child: Text(
                  l10n.reminderReliabilityReady,
                  style: TextStyle(
                    color: tokens.success,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              )
            else if (action != ReminderReliabilityAction.none)
              Text(
                customActionLabel ?? _labelForAction(l10n, action),
                style: TextStyle(
                  color: tokens.dangerColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              color: tokens.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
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
    ReminderReliabilityIssueType.duplicateReminders =>
      l10n.reminderReliabilityDuplicatesTitle,
    ReminderReliabilityIssueType.pendingAlarms =>
      l10n.reminderReliabilityPendingAlarmsTitle,
    ReminderReliabilityIssueType.lastTest =>
      l10n.reminderReliabilityLastTestTitle,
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
    ReminderReliabilityIssueType.duplicateReminders =>
      l10n.reminderReliabilityDuplicatesMessageNone,
    ReminderReliabilityIssueType.pendingAlarms => '',
    ReminderReliabilityIssueType.lastTest => '',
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
    ReminderReliabilityAction.openManufacturerSettings ||
    ReminderReliabilityAction.openFullScreenIntentSettings ||
    ReminderReliabilityAction.openStrongAlarmChannelSettings ||
    ReminderReliabilityAction.openStrongAlarmFallbackChannelSettings ||
    ReminderReliabilityAction.openGentleChannelSettings ||
    ReminderReliabilityAction.openPrayerChannelSettings ||
    ReminderReliabilityAction.openAzkarChannelSettings ||
    ReminderReliabilityAction.openJamaahChannelSettings ||
    ReminderReliabilityAction.openSilentChannelSettings ||
    ReminderReliabilityAction.openManufacturerSettings ||
    ReminderReliabilityAction.openManufacturerOtherPermissions ||
    ReminderReliabilityAction.openAppNotificationSettings =>
      l10n.reminderReliabilityOpenSettings,
    ReminderReliabilityAction.repairDuplicates =>
      l10n.reminderReliabilityRepairDuplicates,
    ReminderReliabilityAction.none => '',
  };
}
