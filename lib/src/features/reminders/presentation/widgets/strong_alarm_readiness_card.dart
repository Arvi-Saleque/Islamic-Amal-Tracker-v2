import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../application/strong_alarm_readiness_controller.dart';

class StrongAlarmReadinessCard extends ConsumerWidget {
  const StrongAlarmReadinessCard({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readiness = ref.watch(strongAlarmReadinessProvider);
    final preferences = ref.watch(strongAlarmReliabilityPreferencesProvider);
    final tokens = context.tokens;

    if (readiness.isLoading || preferences.isLoading) {
      return PremiumCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: LinearProgressIndicator(
          color: tokens.primaryAccent,
          backgroundColor: tokens.cardBackgroundSoft,
        ),
      );
    }

    final readinessValue = readiness.asData?.value;
    if (readinessValue == null) {
      return _ReadinessFrame(
        ready: false,
        compact: compact,
        children: [
          _NoticeText(
            title: AppLocalizations.of(context).strongAlarm_setupNeeded,
            body: AppLocalizations.of(context).strongAlarm_readinessDescription,
          ),
        ],
      );
    }

    return _ReadinessContent(
      readiness: readinessValue,
      preferences:
          preferences.asData?.value ??
          StrongAlarmReliabilityPreferences.defaults,
      compact: compact,
    );
  }
}

class _ReadinessContent extends ConsumerWidget {
  const _ReadinessContent({
    required this.readiness,
    required this.preferences,
    required this.compact,
  });

  final StrongAlarmReadiness readiness;
  final StrongAlarmReliabilityPreferences preferences;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(strongAlarmReadinessProvider.notifier);
    final showRecommended =
        preferences.showBatteryOptimizationGuidance ||
        preferences.showAutoStartGuidance;

    return _ReadinessFrame(
      ready: readiness.requiredReady,
      compact: compact,
      children: [
        _NoticeText(
          title: readiness.requiredReady
              ? l10n.strongAlarm_ready
              : l10n.strongAlarm_setupNeeded,
          body: readiness.requiredReady
              ? l10n.strongAlarm_readinessDescription
              : l10n.strongAlarm_setupNeededDescription,
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionLabel(label: l10n.strongAlarm_required),
        _ReadinessRow(
          icon: Icons.notifications_active_rounded,
          title: l10n.strongAlarm_notifications,
          description: l10n.strongAlarm_notificationsDescription,
          status: readiness.notificationsAllowed
              ? l10n.strongAlarm_allowed
              : l10n.strongAlarm_missing,
          ok: readiness.notificationsAllowed,
          actionLabel: readiness.notificationsAllowed
              ? null
              : l10n.strongAlarm_allow,
          onPressed: readiness.notificationsAllowed
              ? null
              : controller.requestNotifications,
        ),
        _ReadinessRow(
          icon: Icons.alarm_rounded,
          title: l10n.strongAlarm_exactAlarm,
          description: l10n.strongAlarm_exactAlarmDescription,
          status: readiness.exactAlarmAllowed
              ? l10n.strongAlarm_allowed
              : l10n.strongAlarm_missing,
          ok: readiness.exactAlarmAllowed,
          actionLabel: readiness.exactAlarmAllowed
              ? null
              : l10n.strongAlarm_openSettings,
          onPressed: readiness.exactAlarmAllowed
              ? null
              : controller.openExactAlarmSettings,
        ),
        _ReadinessRow(
          icon: Icons.lock_clock_rounded,
          title: l10n.strongAlarm_fullScreenWhenLocked,
          description: l10n.strongAlarm_fullScreenDescription,
          status: readiness.fullScreenIntentAllowed
              ? l10n.strongAlarm_allowed
              : l10n.strongAlarm_missing,
          ok: readiness.fullScreenIntentAllowed,
          actionLabel: readiness.fullScreenIntentAllowed
              ? null
              : l10n.strongAlarm_openSettings,
          onPressed: readiness.fullScreenIntentAllowed
              ? null
              : controller.openFullScreenIntentSettings,
        ),
        _ReadinessRow(
          icon: Icons.priority_high_rounded,
          title: l10n.strongAlarm_channelPriority,
          description: l10n.strongAlarm_channelPriorityDescription,
          status: readiness.alarmChannelHighImportance
              ? l10n.strongAlarm_high
              : l10n.strongAlarm_missing,
          ok: readiness.alarmChannelHighImportance,
          actionLabel: readiness.alarmChannelHighImportance
              ? null
              : l10n.strongAlarm_openSettings,
          onPressed: readiness.alarmChannelHighImportance
              ? null
              : controller.openAlarmNotificationChannelSettings,
        ),
        if (showRecommended) ...[
          const SizedBox(height: AppSpacing.sm),
          _SectionLabel(label: l10n.strongAlarm_recommended),
          if (preferences.showBatteryOptimizationGuidance)
            _ReadinessRow(
              icon: Icons.battery_saver_rounded,
              title: l10n.strongAlarm_batteryOptimization,
              description: l10n.strongAlarm_batteryOptimizationDescription,
              status: readiness.batteryOptimizationIgnored
                  ? l10n.strongAlarm_notOptimized
                  : l10n.strongAlarm_optimized,
              ok: readiness.batteryOptimizationIgnored,
              actionLabel: readiness.batteryOptimizationIgnored
                  ? null
                  : l10n.strongAlarm_disableOptimization,
              onPressed: readiness.batteryOptimizationIgnored
                  ? null
                  : controller.openBatteryOptimizationSettings,
            ),
          if (preferences.showAutoStartGuidance)
            _ReadinessRow(
              icon: Icons.settings_applications_rounded,
              title: l10n.strongAlarm_autoStart,
              description: _autoStartDescription(l10n, readiness.manufacturer),
              status: l10n.strongAlarm_manualCheck,
              ok: true,
              actionLabel: l10n.strongAlarm_openSettings,
              onPressed: controller.openManufacturerAutoStartSettings,
            ),
        ],
        if (!compact) ...[
          const SizedBox(height: AppSpacing.md),
          _ScreenOnNotice(),
        ],
      ],
    );
  }

  String _autoStartDescription(AppLocalizations l10n, String? manufacturer) {
    final code = (manufacturer ?? '').toLowerCase();
    if (code.contains('xiaomi') ||
        code.contains('redmi') ||
        code.contains('poco')) {
      return l10n.strongAlarm_oemXiaomiGuidance;
    }
    if (code.contains('oppo') ||
        code.contains('realme') ||
        code.contains('oneplus')) {
      return l10n.strongAlarm_oemOppoGuidance;
    }
    if (code.contains('vivo') || code.contains('iqoo')) {
      return l10n.strongAlarm_oemVivoGuidance;
    }
    if (code.contains('samsung')) {
      return l10n.strongAlarm_oemSamsungGuidance;
    }
    if (code.contains('huawei') || code.contains('honor')) {
      return l10n.strongAlarm_oemHuaweiGuidance;
    }
    if (code.contains('tecno') ||
        code.contains('infinix') ||
        code.contains('itel')) {
      return l10n.strongAlarm_oemTranssionGuidance;
    }
    return l10n.strongAlarm_autoStartDescription;
  }
}

class _ReadinessFrame extends StatelessWidget {
  const _ReadinessFrame({
    required this.ready,
    required this.children,
    required this.compact,
  });

  final bool ready;
  final bool compact;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = ready ? tokens.successColor : tokens.warningColor;

    return PremiumCard(
      accent: accent,
      padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _NoticeText extends StatelessWidget {
  const _NoticeText({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.normal,
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.tokens.textMuted,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ReadinessRow extends StatelessWidget {
  const _ReadinessRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.status,
    required this.ok,
    this.actionLabel,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String description;
  final String status;
  final bool ok;
  final String? actionLabel;
  final FutureOr<void> Function()? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final statusColor = ok ? tokens.successColor : tokens.warningColor;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: statusColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: AppLineHeights.normal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: textTheme.labelSmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onPressed != null) ...[
            const SizedBox(width: AppSpacing.sm),
            TextButton(
              onPressed: () => onPressed?.call(),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScreenOnNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: tokens.primaryAccent,
              size: 18,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _NoticeText(
                title: l10n.strongAlarm_screenOnNotice,
                body: l10n.strongAlarm_screenOnNoticeDescription,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
