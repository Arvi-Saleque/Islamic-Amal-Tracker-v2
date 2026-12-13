import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../content_filter/presentation/content_filter_providers.dart';
import '../../content_filter/presentation/content_filter_screen.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../../strict/domain/focus_lock.dart';
import '../../strict/presentation/alarm_guard_providers.dart';
import '../../strict/presentation/alarm_guard_screen.dart';
import '../../strict/presentation/daily_limits_providers.dart';
import '../../strict/presentation/daily_limits_screen.dart';
import '../../strict/presentation/focus_lock_providers.dart';
import '../../strict/presentation/focus_lock_screen.dart';
import '../../strict/presentation/salah_lock_providers.dart';
import '../../strict/presentation/salah_lock_screen.dart';
import '../../strict/presentation/sleep_lock_providers.dart';
import '../../strict/presentation/sleep_lock_screen.dart';
import '../../strict/presentation/strict_widgets.dart';
import 'widgets/settings_list.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import '../../strict/presentation/strict_showcase.dart';

/// How many of the four locks are on.
int locksOnCount(WidgetRef ref) => [
  ref.watch(salahLockSettingsProvider).value?.on ?? false,
  ref.watch(focusLockSettingsProvider).value?.on ?? false,
  ref.watch(sleepLockSettingsProvider).value?.on ?? false,
  ref.watch(dailyLimitSettingsProvider).value?.on ?? false,
].where((on) => on).length;

/// The Settings row's state line: the locks that are on, by name
/// ("নামাজ লক চালু · দৈনিক সীমা ২টি"); null when none is on.
String? locksSummary(WidgetRef ref, AppLocalizations l10n) {
  String n(int value) =>
      AppNumberFormatter.localizeDigits('$value', l10n.localeName);
  final daily = ref.watch(dailyLimitSettingsProvider).value;
  final parts = [
    if (ref.watch(salahLockSettingsProvider).value?.on ?? false)
      l10n.lockOnNamed(l10n.salahLockTitle),
    if (ref.watch(focusLockSettingsProvider).value?.on ?? false)
      l10n.lockOnNamed(l10n.focusLockTitle),
    if (ref.watch(sleepLockSettingsProvider).value?.on ?? false)
      l10n.lockOnNamed(l10n.sleepLockTitle),
    if (daily?.on ?? false)
      l10n.settingsDailyLimitCount(
        n(daily!.apps.length + (daily.total == null ? 0 : 1)),
      ),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

String strictLevelLabel(AppLocalizations l10n, StrictDifficulty level) =>
    switch (level) {
      StrictDifficulty.soft => l10n.focusLockSoft,
      StrictDifficulty.medium => l10n.focusLockMedium,
      StrictDifficulty.hard => l10n.hardLevel,
    };

/// "মনোযোগ ও লক": the four locks with on/off switches (a tap on a name
/// opens its page), then the two permissions they need.
class LocksHubPage extends ConsumerStatefulWidget {
  const LocksHubPage({super.key});

  @override
  ConsumerState<LocksHubPage> createState() => _LocksHubPageState();
}

class _LocksHubPageState extends ConsumerState<LocksHubPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back from Android's permission page: read the permissions again.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        refreshStrictPermissions(ref);
        ref.invalidate(alarmGuardStatusProvider);
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        startShowcaseTour(context, ref, LocksHubShowcase.config(context));
      }
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  /// Turning a hard lock off asks first (the 5-minute wait).
  Future<bool> _mayTurnOff(bool on, StrictDifficulty level) async =>
      on ||
      level != StrictDifficulty.hard ||
      await confirmLeaveHardMode(context);

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next != ShowcaseTourId.locks) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          startShowcaseTour(context, ref, LocksHubShowcase.config(context));
        }
      });
    });
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    String n(int value) =>
        AppNumberFormatter.localizeDigits('$value', l10n.localeName);
    String clock(int minutes) => AppTimeFormatter.formatTimeOfDay(
      TimeOfDay(hour: minutes ~/ 60 % 24, minute: minutes % 60),
      l10n.localeName,
    );

    final salah = ref.watch(salahLockSettingsNowProvider);
    final focus = ref.watch(focusLockSettingsNowProvider);
    final sleep = ref.watch(sleepLockSettingsNowProvider);
    final daily = ref.watch(dailyLimitSettingsNowProvider);
    final usage = ref.watch(screenTimeAccessProvider).value ?? false;
    final overlay = ref.watch(overlayPermissionProvider).value ?? false;
    final alarmGuard = ref.watch(alarmGuardStatusProvider).value;

    Widget permission({
      required IconData icon,
      required String title,
      required String need,
      required bool given,
      required VoidCallback onGive,
    }) => SettingsRow(
      icon: icon,
      iconColor: tokens.warningColor,
      title: title,
      subtitle: given ? l10n.permissionGiven : need,
      chevron: false,
      onTap: given ? null : onGive,
      trailing: given
          ? Icon(Icons.check_circle_rounded, color: tokens.successColor)
          : FilledButton.tonal(
              onPressed: onGive,
              child: Text(l10n.permissionGive),
            ),
    );

    final tour = LocksHubShowcase.config(context);
    return SettingsPlainScaffold(
      title: l10n.settingsLocksTitle,
      // The tour reaches the permissions below the screen.
      cacheExtent: 4000,
      children: [
        SettingsGroup(
          children: [
            showcaseStepTarget(
              config: tour,
              key: LocksHubShowcase.salahKey,
              child: SettingsSwitchRow(
                icon: Icons.mosque_rounded,
                iconColor: tokens.prayerAccent,
                title: l10n.salahLockTitle,
                subtitle: salah.on
                    ? '${l10n.lockStatusOn} · ${strictLevelLabel(l10n, salah.difficulty)}'
                    : l10n.salahLockSubtitle,
                value: salah.on,
                onTap: () => _open(const SalahLockScreen()),
                onChanged: (on) async {
                  if (!await _mayTurnOff(on, salah.difficulty)) return;
                  await saveSalahLockSettings(ref, salah.copyWith(on: on));
                },
              ),
            ),
            showcaseStepTarget(
              config: tour,
              key: LocksHubShowcase.focusKey,
              child: SettingsSwitchRow(
                icon: Icons.center_focus_strong_rounded,
                iconColor: tokens.primaryAccent,
                title: l10n.focusLockTitle,
                subtitle: l10n.focusLockSubtitle,
                value: focus.on,
                onTap: () => _open(const FocusLockScreen()),
                onChanged: (on) async {
                  if (!await _mayTurnOff(on, focus.difficulty)) return;
                  await saveFocusLockSettings(ref, focus.copyWith(on: on));
                },
              ),
            ),
            showcaseStepTarget(
              config: tour,
              key: LocksHubShowcase.sleepKey,
              child: SettingsSwitchRow(
                icon: Icons.bedtime_rounded,
                iconColor: tokens.infoColor,
                title: l10n.sleepLockTitle,
                subtitle:
                    '${clock(sleep.start)} – ${sleep.endAtFajr ? l10n.sleepUntilFajr : clock(sleep.end)}',
                value: sleep.on,
                onTap: () => _open(const SleepLockScreen()),
                onChanged: (on) async {
                  if (!await _mayTurnOff(on, sleep.difficulty)) return;
                  await saveSleepLockSettings(ref, sleep.copyWith(on: on));
                },
              ),
            ),
            showcaseStepTarget(
              config: tour,
              key: LocksHubShowcase.dailyKey,
              child: SettingsRow(
                icon: Icons.hourglass_bottom_rounded,
                iconColor: tokens.warningColor,
                title: l10n.dailyLimitTitle,
                subtitle: daily.on && daily.hasLimits
                    ? l10n.dailyLimitAppsCount(
                        n(daily.apps.length + (daily.total == null ? 0 : 1)),
                      )
                    : l10n.dailyLimitSubtitle,
                onTap: () => _open(const DailyLimitsScreen()),
              ),
            ),
          ],
        ),
        // Content filter (Android only).
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
          SettingsGroupLabel(l10n.contentFilterSection),
          SettingsGroup(
            children: [
              SettingsRow(
                key: const ValueKey('locks-content-filter'),
                icon: Icons.shield_rounded,
                iconColor: tokens.successColor,
                title: l10n.contentFilterTitle,
                subtitle: contentFilterSummary(
                  ref.watch(contentFilterSettingsNowProvider),
                  l10n,
                ),
                onTap: () => _open(const ContentFilterScreen()),
              ),
            ],
          ),
        ],
        // Strict alarm protection (Android only).
        if (alarmGuard != null &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android) ...[
          SettingsGroupLabel(l10n.alarmGuardSection),
          SettingsGroup(
            children: [
              SettingsRow(
                key: const ValueKey('locks-alarm-guard'),
                icon: Icons.alarm_on_rounded,
                iconColor: tokens.dangerColor,
                title: l10n.alarmGuardTitle,
                subtitle: alarmGuardSummary(alarmGuard, l10n),
                onTap: () => _open(const AlarmGuardScreen()),
              ),
            ],
          ),
        ],
        SettingsGroupLabel(l10n.settingsLocksPermissionsTitle),
        showcaseStepTarget(
          config: tour,
          key: LocksHubShowcase.permissionsKey,
          child: SettingsGroup(
            children: [
              permission(
                icon: Icons.bar_chart_rounded,
                title: l10n.usageAccessTitle,
                need: l10n.usageAccessNeeded,
                given: usage,
                onGive: () =>
                    ref.read(screenTimeApiProvider).openUsageAccessSettings(),
              ),
              permission(
                icon: Icons.layers_rounded,
                title: l10n.overlayTitle,
                need: l10n.overlayNeeded,
                given: overlay,
                onGive: () =>
                    ref.read(salahLockApiProvider).openOverlaySettings(),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            l10n.locksHubHint,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// A small "চালু / বন্ধ / ২টি বাকি / সিঙ্ক হয়েছে" chip at the end of a row.
class SettingsStatusChip extends StatelessWidget {
  const SettingsStatusChip({
    required this.label,
    this.positive = false,
    this.warning = false,
    this.icon,
    super.key,
  });

  final String label;
  final bool positive;
  final bool warning;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = warning
        ? tokens.warningColor
        : positive
        ? tokens.successColor
        : tokens.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 2),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
