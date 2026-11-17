import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../reminders/application/strong_alarm_readiness_controller.dart';
import '../../reminders/data/reminder_reliability_service.dart';
import '../../reminders/presentation/settings/device_alarm_settings_card.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../../strict/presentation/salah_lock_providers.dart';
import '../../strict/presentation/strict_widgets.dart';
import '../application/phone_reliability.dart';
import 'locks_hub_page.dart';
import 'widgets/settings_list.dart';

/// Location on and allowed (for prayer times from where the user is).
final phoneLocationReadyProvider = FutureProvider<bool>((ref) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  } catch (_) {
    return false;
  }
});

/// The notification permission was asked once in this app run; Android shows
/// its dialog only a few times, so later taps open the app's notification
/// settings instead.
final _notificationsAskedProvider =
    NotifierProvider<_NotificationsAskedController, bool>(
      _NotificationsAskedController.new,
    );

class _NotificationsAskedController extends Notifier<bool> {
  @override
  bool build() => false;

  void markAsked() => state = true;
}

/// [PhoneCheckFacts] from the reminder status; the rest as given.
PhoneCheckFacts phoneCheckFactsFromStatus(
  ReminderReliabilityStatus status, {
  bool autoStartAcknowledged = false,
  bool locksOn = false,
  bool usageAccess = true,
  bool overlay = true,
  bool? locationReady = true,
}) => PhoneCheckFacts(
  notificationsAllowed: status.notificationsAllowed,
  exactAlarmAllowed: status.exactAlarmAllowed,
  fullScreenAllowed: status.fullScreenIntentLikelyAllowed,
  alarmChannelUrgent: status.strongAlarmChannelEnabled,
  batteryUnrestricted: status.batteryOptimizationIgnored,
  manufacturer: status.manufacturer,
  canOpenAutoStart: status.canOpenManufacturerSettings,
  autoStartAcknowledged: autoStartAcknowledged,
  locksOn: locksOn,
  usageAccess: usageAccess,
  overlay: overlay,
  locationReady: locationReady,
);

/// The phone's state for [phoneCheckRows]; null until it has been read.
PhoneCheckFacts? watchPhoneCheckFacts(WidgetRef ref) {
  final status = ref.watch(reminderReliabilityStatusProvider).value;
  if (status == null) return null;
  final locksOn = locksOnCount(ref) > 0;
  return phoneCheckFactsFromStatus(
    status,
    autoStartAcknowledged: ref.watch(autoStartAcknowledgedProvider),
    locksOn: locksOn,
    usageAccess:
        !locksOn || (ref.watch(screenTimeAccessProvider).value ?? false),
    overlay: !locksOn || (ref.watch(overlayPermissionProvider).value ?? false),
    locationReady: ref.watch(phoneLocationReadyProvider).value,
  );
}

/// "N টি বাকি" for the Settings row (0 until the phone has been read).
int watchPhoneChecksMissing(WidgetRef ref) {
  final facts = watchPhoneCheckFacts(ref);
  return facts == null ? 0 : phoneChecksMissing(phoneCheckRows(facts));
}

/// Opens the Android page (or dialog) that turns [check] on.
Future<void> runPhoneCheck(
  WidgetRef ref,
  PhoneCheck check,
  PhoneCheckFacts facts,
) async {
  // Read everything before the first await: the row may be gone by the
  // time the user comes back from Android's settings.
  final status = ref.read(reminderReliabilityStatusProvider.notifier);
  final autoStart = ref.read(autoStartAcknowledgedProvider.notifier);
  Future<void> open(ReminderReliabilityAction action) =>
      status.openAction(action);

  switch (check) {
    case PhoneCheck.notifications:
      if (ref.read(_notificationsAskedProvider)) {
        await open(ReminderReliabilityAction.openAppNotificationSettings);
      } else {
        ref.read(_notificationsAskedProvider.notifier).markAsked();
        await open(ReminderReliabilityAction.requestNotifications);
        await status.refresh();
      }
    case PhoneCheck.exactAlarm:
      await open(ReminderReliabilityAction.openExactAlarmSettings);
    case PhoneCheck.fullScreen:
      await open(ReminderReliabilityAction.openFullScreenIntentSettings);
    case PhoneCheck.alarmChannel:
      await open(ReminderReliabilityAction.openStrongAlarmChannelSettings);
    case PhoneCheck.battery:
      await open(ReminderReliabilityAction.requestIgnoreBatteryOptimizations);
    case PhoneCheck.autoStart:
      // Android can't tell whether auto-start is on: open the brand's page
      // when there is one and take the user's word for it.
      if (facts.canOpenAutoStart) {
        await open(ReminderReliabilityAction.openManufacturerSettings);
      }
      await autoStart.acknowledge();
    case PhoneCheck.usageAccess:
      await ref.read(screenTimeApiProvider).openUsageAccessSettings();
    case PhoneCheck.overlay:
      await ref.read(salahLockApiProvider).openOverlaySettings();
    case PhoneCheck.location:
      try {
        if (!await Geolocator.isLocationServiceEnabled()) {
          await Geolocator.openLocationSettings();
        } else if (await Geolocator.checkPermission() ==
            LocationPermission.deniedForever) {
          await Geolocator.openAppSettings();
        } else {
          await Geolocator.requestPermission();
        }
        // The page reads it again on resume too.
        ref.invalidate(phoneLocationReadyProvider);
      } catch (_) {}
  }
}

String phoneCheckTitle(AppLocalizations l10n, PhoneCheck check) =>
    switch (check) {
      PhoneCheck.notifications => l10n.phoneCheckNotificationsTitle,
      PhoneCheck.exactAlarm => l10n.phoneCheckExactTitle,
      PhoneCheck.fullScreen => l10n.phoneCheckFullScreenTitle,
      PhoneCheck.alarmChannel => l10n.phoneCheckAlarmChannelTitle,
      PhoneCheck.battery => l10n.reliabilityPromptBatteryTitle,
      PhoneCheck.autoStart => l10n.reliabilityPromptAutoStartTitle,
      PhoneCheck.usageAccess => l10n.usageAccessTitle,
      PhoneCheck.overlay => l10n.overlayTitle,
      PhoneCheck.location => l10n.permissionsPageLocationAccess,
    };

String _brandName(String? manufacturer) {
  final trimmed = manufacturer?.trim() ?? '';
  if (trimmed.isEmpty) return trimmed;
  return trimmed[0].toUpperCase() + trimmed.substring(1);
}

/// Why the app needs [check] (shown while it is missing).
String phoneCheckNeed(
  AppLocalizations l10n,
  PhoneCheck check,
  PhoneCheckFacts facts,
) => switch (check) {
  PhoneCheck.notifications => l10n.phoneCheckNotificationsNeed,
  PhoneCheck.exactAlarm => l10n.phoneCheckExactNeed,
  PhoneCheck.fullScreen => l10n.phoneCheckFullScreenNeed,
  PhoneCheck.alarmChannel => l10n.phoneCheckAlarmChannelNeed,
  PhoneCheck.battery => l10n.reliabilityPromptBatteryDesc,
  PhoneCheck.autoStart => l10n.reliabilityPromptAutoStartDesc(
    _brandName(facts.manufacturer),
  ),
  PhoneCheck.usageAccess => l10n.usageAccessNeeded,
  PhoneCheck.overlay => l10n.overlayNeeded,
  PhoneCheck.location => l10n.phoneCheckLocationNeed,
};

IconData phoneCheckIcon(PhoneCheck check) => switch (check) {
  PhoneCheck.notifications => Icons.notifications_active_rounded,
  PhoneCheck.exactAlarm => Icons.alarm_on_rounded,
  PhoneCheck.fullScreen => Icons.fullscreen_rounded,
  PhoneCheck.alarmChannel => Icons.campaign_rounded,
  PhoneCheck.battery => Icons.battery_charging_full_rounded,
  PhoneCheck.autoStart => Icons.rocket_launch_rounded,
  PhoneCheck.usageAccess => Icons.bar_chart_rounded,
  PhoneCheck.overlay => Icons.layers_rounded,
  PhoneCheck.location => Icons.location_on_rounded,
};

/// One check: why it is needed, then ✓ or a button that turns it on.
class PhoneCheckTile extends ConsumerWidget {
  const PhoneCheckTile({required this.row, required this.facts, super.key});

  final PhoneCheckRow row;
  final PhoneCheckFacts facts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final check = row.check;
    final checking =
        check == PhoneCheck.location && facts.locationReady == null;

    final String subtitle;
    if (checking) {
      subtitle = l10n.settingsCheckingStatus;
    } else if (row.ready) {
      subtitle = check == PhoneCheck.autoStart
          ? l10n.phoneCheckAutoStartDone
          : l10n.permissionGiven;
    } else {
      subtitle = phoneCheckNeed(l10n, check, facts);
    }

    // Auto-start without a page to open: the user only confirms.
    final buttonLabel = check == PhoneCheck.autoStart && !facts.canOpenAutoStart
        ? l10n.reliabilityPromptDoneIt
        : l10n.permissionGive;
    void run() => unawaited(runPhoneCheck(ref, check, facts));

    return SettingsRow(
      icon: phoneCheckIcon(check),
      iconColor: row.ready ? tokens.successColor : tokens.warningColor,
      title: phoneCheckTitle(l10n, check),
      subtitle: subtitle,
      chevron: false,
      onTap: row.ready || checking ? null : run,
      trailing: checking
          ? null
          : row.ready
          ? Icon(Icons.check_circle_rounded, color: tokens.successColor)
          : FilledButton.tonal(onPressed: run, child: Text(buttonLabel)),
    );
  }
}

/// "ফোন যেন রিমাইন্ডার না আটকায়": every phone setting the app needs, in one
/// list, each with ✓ or a button. Read again whenever the user comes back
/// from Android's settings.
class PhoneReliabilityPage extends ConsumerStatefulWidget {
  const PhoneReliabilityPage({super.key});

  @override
  ConsumerState<PhoneReliabilityPage> createState() =>
      _PhoneReliabilityPageState();
}

class _PhoneReliabilityPageState extends ConsumerState<PhoneReliabilityPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The reminder status reads itself again on resume; these don't.
    _lifecycle = AppLifecycleListener(onResume: _refreshOthers);
  }

  void _refreshOthers() {
    ref.invalidate(phoneLocationReadyProvider);
    ref.invalidate(strongAlarmReadinessProvider);
    refreshStrictPermissions(ref);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final statusAsync = ref.watch(reminderReliabilityStatusProvider);
    final facts = watchPhoneCheckFacts(ref);

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Text(
          l10n.phoneCheckIntro,
          style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
    ];

    if (facts == null) {
      children.add(
        statusAsync.hasError && !statusAsync.isLoading
            ? SettingsGroup(
                children: [
                  SettingsRow(
                    icon: Icons.error_outline_rounded,
                    iconColor: tokens.warningColor,
                    title: l10n.phoneCheckReadFailed,
                    chevron: false,
                    trailing: TextButton(
                      onPressed: () => ref
                          .read(reminderReliabilityStatusProvider.notifier)
                          .refresh(),
                      child: Text(l10n.strongAlarm_refresh),
                    ),
                  ),
                ],
              )
            : const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              ),
      );
    } else {
      final rows = phoneCheckRows(facts);
      final missing = phoneChecksMissing(rows);
      String n(int value) =>
          AppNumberFormatter.localizeDigits('$value', l10n.localeName);
      Widget group(PhoneCheckGroup which) => SettingsGroup(
        children: [
          for (final row in rows.where((row) => row.group == which))
            PhoneCheckTile(
              key: ValueKey('phone-check.${row.check.name}'),
              row: row,
              facts: facts,
            ),
        ],
      );
      final brand = _brandName(facts.manufacturer);

      children.addAll([
        SettingsGroup(
          color: (missing == 0 ? tokens.successColor : tokens.warningColor)
              .withValues(alpha: 0.08),
          children: [
            SettingsRow(
              key: const ValueKey('phone-check.summary'),
              icon: missing == 0
                  ? Icons.verified_rounded
                  : Icons.warning_amber_rounded,
              iconColor: missing == 0
                  ? tokens.successColor
                  : tokens.warningColor,
              title: missing == 0
                  ? l10n.phoneCheckAllReadyTitle
                  : l10n.phoneCheckMissingTitle(n(missing)),
              subtitle: missing == 0
                  ? l10n.phoneCheckAllReadyBody
                  : l10n.phoneCheckMissingBody,
              chevron: false,
            ),
          ],
        ),
        SettingsGroupLabel(l10n.phoneCheckGroupAlerts),
        group(PhoneCheckGroup.alerts),
        SettingsGroupLabel(l10n.phoneCheckGroupBackground),
        group(PhoneCheckGroup.background),
        if (brand.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          SettingsGroup(
            children: [
              Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: const ValueKey('phone-check.brand-guide'),
                  leading: Icon(
                    Icons.phone_android_rounded,
                    color: tokens.infoColor,
                  ),
                  title: Text(
                    l10n.phoneCheckBrandGuide(brand),
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  children: [
                    DeviceAlarmSettingsCard(
                      manufacturer: facts.manufacturer ?? '',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
        if (facts.locksOn) ...[
          SettingsGroupLabel(l10n.phoneCheckGroupLocks),
          group(PhoneCheckGroup.locks),
        ],
        SettingsGroupLabel(l10n.phoneCheckGroupOther),
        group(PhoneCheckGroup.other),
        SettingsGroupLabel(l10n.phoneCheckGroupMore),
        const ReliabilityGuidanceSwitches(),
        const SizedBox(height: AppSpacing.sm),
        const _ScreenOnBehaviorNote(),
      ]);
    }

    return SettingsPlainScaffold(
      title: l10n.settingsReliabilityTitle,
      children: children,
    );
  }
}

/// The warnings the user can turn off (battery and auto-start tips, strict
/// warnings before saving a strong alarm).
class ReliabilityGuidanceSwitches extends ConsumerWidget {
  const ReliabilityGuidanceSwitches({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value =
        ref.watch(strongAlarmReliabilityPreferencesProvider).value ??
        StrongAlarmReliabilityPreferences.defaults;
    final controller = ref.read(
      strongAlarmReliabilityPreferencesProvider.notifier,
    );
    return SettingsGroup(
      children: [
        SettingsSwitchRow(
          icon: Icons.battery_alert_rounded,
          title: l10n.strongAlarm_showBatteryOptimizationGuidance,
          subtitle: l10n.strongAlarm_showBatteryOptimizationGuidanceDescription,
          value: value.showBatteryOptimizationGuidance,
          onChanged: controller.setShowBatteryOptimizationGuidance,
        ),
        SettingsSwitchRow(
          icon: Icons.rocket_launch_rounded,
          title: l10n.strongAlarm_showAutoStartGuidance,
          subtitle: l10n.strongAlarm_showAutoStartGuidanceDescription,
          value: value.showAutoStartGuidance,
          onChanged: controller.setShowAutoStartGuidance,
        ),
        SettingsSwitchRow(
          icon: Icons.rule_rounded,
          title: l10n.strongAlarm_strictReliabilityWarnings,
          subtitle: l10n.strongAlarm_strictReliabilityWarningsDescription,
          value: value.strictReliabilityWarnings,
          onChanged: controller.setStrictReliabilityWarnings,
        ),
      ],
    );
  }
}

/// What happens when an alarm rings while the screen is on.
class _ScreenOnBehaviorNote extends StatelessWidget {
  const _ScreenOnBehaviorNote();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return SettingsGroup(
      children: [
        SettingsRow(
          icon: Icons.info_outline_rounded,
          iconColor: tokens.infoColor,
          title: l10n.strongAlarm_screenOnBehaviorTitle,
          subtitle: l10n.strongAlarm_screenOnBehaviorDescription,
          chevron: false,
        ),
      ],
    );
  }
}
