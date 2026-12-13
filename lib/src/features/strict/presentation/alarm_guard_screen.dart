import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../settings/presentation/widgets/settings_list.dart';
import '../data/alarm_guard_api.dart';
import 'alarm_guard_providers.dart';

/// Settings → Focus & locks → Strict alarm: the switch, what it does, and
/// the two Android permissions it needs (accessibility, device admin).
class AlarmGuardScreen extends ConsumerStatefulWidget {
  const AlarmGuardScreen({super.key});

  @override
  ConsumerState<AlarmGuardScreen> createState() => _AlarmGuardScreenState();
}

class _AlarmGuardScreenState extends ConsumerState<AlarmGuardScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back from Android's settings: read the permissions again.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(alarmGuardStatusProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  AlarmGuardApi get _api => ref.read(alarmGuardApiProvider);

  Future<void> _setEnabled(bool on) async {
    await _api.setEnabled(on);
    ref.invalidate(alarmGuardStatusProvider);
  }

  /// Play asks for a clear disclosure, in the app, right before the user is
  /// sent to turn on the accessibility service.
  Future<void> _giveAccessibility() async {
    final agreed = await showAlarmGuardDisclosure(context);
    if (!agreed) return;
    await _api.openAccessibilitySettings();
  }

  Future<void> _giveDeviceAdmin() async {
    await _api.requestDeviceAdmin();
  }

  Future<void> _removeDeviceAdmin() async {
    await _api.removeDeviceAdmin();
    ref.invalidate(alarmGuardStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final status =
        ref.watch(alarmGuardStatusProvider).value ?? const AlarmGuardStatus();

    Widget point(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: tokens.primaryAccent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: textTheme.bodyMedium)),
        ],
      ),
    );

    Widget permission({
      required IconData icon,
      required String title,
      required String need,
      required bool given,
      required VoidCallback onGive,
      VoidCallback? onRemove,
    }) => SettingsRow(
      icon: icon,
      iconColor: tokens.warningColor,
      title: title,
      subtitle: given ? l10n.permissionGiven : need,
      chevron: false,
      onTap: given ? null : onGive,
      trailing: given
          ? (onRemove == null
                ? Icon(Icons.check_circle_rounded, color: tokens.successColor)
                : TextButton(
                    onPressed: onRemove,
                    child: Text(l10n.alarmGuardAdminRemove),
                  ))
          : FilledButton.tonal(
              onPressed: onGive,
              child: Text(l10n.permissionGive),
            ),
    );

    return SettingsPlainScaffold(
      title: l10n.alarmGuardTitle,
      children: [
        SettingsGroup(
          children: [
            SettingsSwitchRow(
              key: const ValueKey('alarm-guard-switch'),
              icon: Icons.alarm_on_rounded,
              iconColor: tokens.primaryAccent,
              title: l10n.alarmGuardSwitch,
              subtitle: l10n.alarmGuardSubtitle,
              value: status.enabled,
              onChanged: _setEnabled,
            ),
          ],
        ),
        SettingsGroupLabel(l10n.alarmGuardWhatTitle),
        SettingsGroup(
          padded: true,
          children: [
            point(Icons.restart_alt_rounded, l10n.alarmGuardWhatReboot),
            point(Icons.volume_up_rounded, l10n.alarmGuardWhatVolume),
            point(Icons.power_settings_new_rounded, l10n.alarmGuardWhatPower),
            point(Icons.delete_forever_rounded, l10n.alarmGuardWhatUninstall),
          ],
        ),
        if (status.enabled) ...[
          SettingsGroupLabel(l10n.settingsLocksPermissionsTitle),
          SettingsGroup(
            children: [
              permission(
                icon: Icons.accessibility_new_rounded,
                title: l10n.alarmGuardAccessibilityTitle,
                need: l10n.alarmGuardAccessibilityNeed,
                given: status.accessibility,
                onGive: _giveAccessibility,
              ),
              permission(
                icon: Icons.admin_panel_settings_rounded,
                title: l10n.alarmGuardAdminTitle,
                need: l10n.alarmGuardAdminNeed,
                given: status.deviceAdmin,
                onGive: _giveDeviceAdmin,
                onRemove: _removeDeviceAdmin,
              ),
            ],
          ),
        ],
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            l10n.alarmGuardLimits,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// The disclosure shown before the accessibility settings open. Returns true
/// only when the user taps "agree".
Future<bool> showAlarmGuardDisclosure(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final agreed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.alarmGuardDisclosureTitle),
      content: SingleChildScrollView(
        child: Text(l10n.alarmGuardDisclosureBody),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.alarmGuardDisclosureDecline),
        ),
        FilledButton(
          key: const ValueKey('alarm-guard-agree'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.alarmGuardDisclosureAgree),
        ),
      ],
    ),
  );
  return agreed ?? false;
}

/// The row's state line on the locks page.
String alarmGuardSummary(AlarmGuardStatus status, AppLocalizations l10n) {
  if (!status.enabled) return l10n.alarmGuardSubtitle;
  if (status.missing == 0) return l10n.lockStatusOn;
  final n = AppNumberFormatter.localizeDigits(
    '${status.missing}',
    l10n.localeName,
  );
  return '${l10n.lockStatusOn} · ${l10n.alarmGuardMissingCount(n)}';
}
