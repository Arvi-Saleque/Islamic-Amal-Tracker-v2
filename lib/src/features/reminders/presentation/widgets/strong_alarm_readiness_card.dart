import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../settings/presentation/phone_reliability_page.dart';
import '../../application/strong_alarm_readiness_controller.dart';

class StrongAlarmReadinessCard extends ConsumerWidget {
  const StrongAlarmReadinessCard({
    super.key,
    this.compact = false,
    this.onOpenSettings,
  });

  final bool compact;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readiness = ref.watch(strongAlarmReadinessProvider);
    final preferences = ref.watch(strongAlarmReliabilityPreferencesProvider);
    final tokens = context.tokens;
    // "এখন ঠিক করুন" opens the one page with every phone setting (the
    // ready card keeps its button only when the caller gives one).
    final openSettings =
        onOpenSettings ??
        () => Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(builder: (_) => const PhoneReliabilityPage()),
        );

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
      return _StatusSummaryCard(
        ready: false,
        icon: Icons.warning_amber_rounded,
        title: AppLocalizations.of(context).strongAlarm_compactSetupNeededTitle,
        description: AppLocalizations.of(
          context,
        ).strongAlarm_compactSetupNeededDescription,
        actionLabel: AppLocalizations.of(context).strongAlarm_fixNow,
        onPressed: openSettings,
      );
    }

    final preferenceValue =
        preferences.asData?.value ?? StrongAlarmReliabilityPreferences.defaults;

    if (compact) {
      return _CompactReadinessSummary(
        readiness: readinessValue,
        preferences: preferenceValue,
        onOpenSettings: onOpenSettings,
        onFix: openSettings,
      );
    }

    return _DetailedReadinessCards(
      readiness: readinessValue,
      preferences: preferenceValue,
    );
  }
}

class _CompactReadinessSummary extends StatelessWidget {
  const _CompactReadinessSummary({
    required this.readiness,
    required this.preferences,
    required this.onFix,
    this.onOpenSettings,
  });

  final StrongAlarmReadiness readiness;
  final StrongAlarmReliabilityPreferences preferences;
  final VoidCallback? onOpenSettings;

  /// "এখন ঠিক করুন" while something required is missing.
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasOptionalTips =
        (preferences.showBatteryOptimizationGuidance &&
            !readiness.batteryOptimizationIgnored) ||
        preferences.showAutoStartGuidance;

    if (!readiness.requiredReady) {
      return _StatusSummaryCard(
        ready: false,
        icon: Icons.warning_amber_rounded,
        title: l10n.strongAlarm_compactSetupNeededTitle,
        description: l10n.strongAlarm_compactSetupNeededDescription,
        actionLabel: l10n.strongAlarm_fixNow,
        onPressed: onFix,
      );
    }

    return _StatusSummaryCard(
      ready: true,
      icon: Icons.alarm_on_rounded,
      title: l10n.strongAlarm_compactReadyTitle,
      description: hasOptionalTips
          ? l10n.strongAlarm_compactReadyWithTipsDescription
          : l10n.strongAlarm_compactReadyDescription,
      note: l10n.strongAlarm_compactReadyScreenOnNote,
      actionLabel: hasOptionalTips
          ? l10n.strongAlarm_viewTips
          : l10n.strongAlarm_reliabilitySettings,
      onPressed: onOpenSettings,
    );
  }
}

class _DetailedReadinessCards extends ConsumerWidget {
  const _DetailedReadinessCards({
    required this.readiness,
    required this.preferences,
  });

  final StrongAlarmReadiness readiness;
  final StrongAlarmReliabilityPreferences preferences;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(strongAlarmReadinessProvider.notifier);
    final showRecommended =
        preferences.showBatteryOptimizationGuidance ||
        preferences.showAutoStartGuidance;

    return Column(
      children: [
        _StatusSummaryCard(
          ready: readiness.requiredReady,
          icon: readiness.requiredReady
              ? Icons.check_circle_rounded
              : Icons.warning_amber_rounded,
          title: readiness.requiredReady
              ? l10n.strongAlarm_compactReadyTitle
              : l10n.strongAlarm_compactSetupNeededTitle,
          description: readiness.requiredReady
              ? l10n.strongAlarm_compactReadyDescription
              : l10n.strongAlarm_compactSetupNeededDescription,
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: l10n.strongAlarm_required,
          children: [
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
              title: l10n.strongAlarm_alarmNotificationPriorityTitle,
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
          ],
        ),
        if (showRecommended) ...[
          const SizedBox(height: AppSpacing.md),
          _SectionCard(
            title: l10n.strongAlarm_recommended,
            children: [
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
                  title: l10n.strongAlarm_autoStartBackgroundTitle,
                  description: _autoStartDescription(
                    l10n,
                    readiness.manufacturer,
                  ),
                  status: l10n.strongAlarm_manualCheck,
                  ok: true,
                  actionLabel: l10n.strongAlarm_openSettings,
                  onPressed: controller.openManufacturerAutoStartSettings,
                ),
            ],
          ),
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

class _StatusSummaryCard extends StatelessWidget {
  const _StatusSummaryCard({
    required this.ready,
    required this.icon,
    required this.title,
    required this.description,
    this.note,
    this.actionLabel,
    this.onPressed,
  });

  final bool ready;
  final IconData icon;
  final String title;
  final String description;
  final String? note;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = ready ? tokens.successColor : tokens.warningColor;

    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackAction = constraints.maxWidth < 360;
          final action = actionLabel != null && onPressed != null
              ? TextButton(onPressed: onPressed, child: Text(actionLabel!))
              : null;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        height: AppLineHeights.normal,
                      ),
                    ),
                    if (note != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        note!,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textMuted,
                          height: AppLineHeights.normal,
                        ),
                      ),
                    ],
                    if (stackAction && action != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Align(alignment: Alignment.centerLeft, child: action),
                    ],
                  ],
                ),
              ),
              if (!stackAction && action != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Flexible(flex: 0, child: action),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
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
    final statusColor = ok ? tokens.successColor : tokens.warningColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackAction = constraints.maxWidth < 430;
        final action = actionLabel == null || onPressed == null
            ? null
            : TextButton(
                onPressed: () => onPressed?.call(),
                child: Text(actionLabel!),
              );

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: statusColor),
              const SizedBox(width: AppSpacing.sm),
              if (stackAction)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ReadinessRowText(
                        title: title,
                        description: description,
                        status: status,
                        statusColor: statusColor,
                      ),
                      if (action != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Align(alignment: Alignment.centerLeft, child: action),
                      ],
                    ],
                  ),
                )
              else ...[
                Expanded(
                  child: _ReadinessRowText(
                    title: title,
                    description: description,
                    status: status,
                    statusColor: statusColor,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  action,
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ReadinessRowText extends StatelessWidget {
  const _ReadinessRowText({
    required this.title,
    required this.description,
    required this.status,
    required this.statusColor,
  });

  final String title;
  final String description;
  final String status;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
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
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
