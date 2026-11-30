import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../focus/presentation/focus_text.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../screen_time/domain/screen_time_rules.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import '../domain/daily_limits.dart';
import '../domain/focus_lock.dart';
import 'daily_limits_providers.dart';
import 'salah_lock_providers.dart';
import 'strict_widgets.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import 'strict_showcase.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

String _minutes(AppLocalizations l10n, int minutes) => minutes <= 0
    ? l10n.salahLockMinutes(focusDigits(l10n, 0))
    : focusDuration(l10n, minutes * 60);

/// Daily limits (phase 5c-2): a total for the time-wasting apps, a limit
/// per app, the difficulty; a warning 5 minutes before, then a lock until
/// midnight.
class DailyLimitsScreen extends ConsumerStatefulWidget {
  const DailyLimitsScreen({super.key});

  @override
  ConsumerState<DailyLimitsScreen> createState() => _DailyLimitsScreenState();
}

class _DailyLimitsScreenState extends ConsumerState<DailyLimitsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        startShowcaseTour(
          context,
          ref,
          StrictShowcase.config(context, ShowcaseTourId.dailyLimits),
        );
      }
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshStrictPermissions(ref);
      ref.invalidate(dailyLimitUsageProvider);
    }
  }

  Future<void> _save(DailyLimitSettings settings) =>
      saveDailyLimitSettings(ref, settings);

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next != ShowcaseTourId.dailyLimits) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          startShowcaseTour(
            context,
            ref,
            StrictShowcase.config(context, ShowcaseTourId.dailyLimits),
          );
        }
      });
    });
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.warningColor;
    final settings = ref.watch(dailyLimitSettingsNowProvider);
    final granted = ref.watch(strictPermissionsGrantedProvider);
    final usage = ref.watch(dailyLimitUsageProvider).value;
    final apps = ref.watch(launchableAppsProvider).value ?? const [];
    final labels = {for (final a in apps) a.packageName: a.label};
    final total = settings.total;

    String? usedLine(int limit, int? usedMs) {
      if (usedMs == null) return null;
      return l10n.dailyLimitUsedLeft(
        _minutes(l10n, usedMs ~/ 60000),
        _minutes(l10n, dailyLimitMinutesLeft(limit, usedMs)),
      );
    }

    return SettingsDetailScaffold(
      // The lock's tour reaches rows below the screen.
      cacheExtent: 4000,
      title: l10n.dailyLimitTitle,
      subtitle: l10n.dailyLimitSubtitle,
      icon: Icons.hourglass_bottom_rounded,
      accent: accent,
      children: [
        StrictShowcase.target(
          context,
          ShowcaseTourId.dailyLimits,
          StrictTourStep.intro,
          PremiumCard(
            accent: accent,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.dailyLimitIntro,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: settings.on,
                  activeThumbColor: accent,
                  title: Text(
                    l10n.dailyLimitMasterSwitch,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onChanged: (on) async {
                    if (!on &&
                        settings.difficulty == StrictDifficulty.hard &&
                        !await confirmLeaveHardMode(context)) {
                      return;
                    }
                    await _save(settings.copyWith(on: on));
                  },
                ),
                if (settings.on && !granted)
                  Text(
                    l10n.salahLockNeedsPermission,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.warningColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        StrictShowcase.target(
          context,
          ShowcaseTourId.dailyLimits,
          StrictTourStep.permissions,
          StrictPermissionSection(accent: accent),
        ),
        const SizedBox(height: AppSpacing.lg),
        StrictShowcase.target(
          context,
          ShowcaseTourId.dailyLimits,
          StrictTourStep.when,
          PremiumSectionTitle(label: l10n.dailyLimitTotalTitle),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: total != null,
                activeThumbColor: accent,
                title: Text(l10n.dailyLimitTotalSwitch),
                subtitle: Text(
                  l10n.dailyLimitTotalHint,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                onChanged: (on) => _save(
                  settings.withTotal(on ? 2 * dailyLimitDefaultMinutes : null),
                ),
              ),
              if (total != null) ...[
                _MinutesStepper(
                  value: total,
                  accent: accent,
                  onChanged: (m) => _save(settings.withTotal(m)),
                ),
                if (usedLine(total, usage?.wasteMs) case final line?)
                  Text(
                    line,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        StrictShowcase.target(
          context,
          ShowcaseTourId.dailyLimits,
          StrictTourStep.apps,
          PremiumSectionTitle(label: l10n.dailyLimitAppsTitle),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final entry in settings.apps.entries) ...[
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        labels[entry.key] ?? entry.key,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.dailyLimitRemove,
                      onPressed: () => _save(settings.withApp(entry.key, null)),
                      icon: Icon(Icons.close_rounded, color: tokens.textMuted),
                    ),
                  ],
                ),
                _MinutesStepper(
                  value: entry.value,
                  accent: accent,
                  onChanged: (m) => _save(settings.withApp(entry.key, m)),
                ),
                if (usedLine(entry.value, usage?.apps[entry.key] ?? 0)
                    case final line? when usage != null)
                  Text(
                    line,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PremiumPillButton(
            label: l10n.dailyLimitAddApp,
            leadingIcon: Icons.add_rounded,
            accentColor: accent,
            onPressed: () => _showAddApp(context, settings),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.focusLockDifficultyTitle),
        const SizedBox(height: AppSpacing.sm),
        StrictShowcase.target(
          context,
          ShowcaseTourId.dailyLimits,
          StrictTourStep.difficulty,
          StrictDifficultyPicker(
            value: settings.difficulty,
            accent: accent,
            onChanged: (d) => _save(settings.copyWith(difficulty: d)),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumInfoStrip(
          icon: Icons.notifications_active_rounded,
          accent: accent,
          child: Text(l10n.dailyLimitHowItWorks, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumInfoStrip(
          icon: Icons.phone_android_rounded,
          accent: tokens.textMuted,
          child: Text(l10n.dailyLimitPhoneOnly, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Future<void> _showAddApp(BuildContext context, DailyLimitSettings settings) {
    return showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (_) => _AddAppSheet(
        onPick: (pkg) => _save(
          ref
              .read(dailyLimitSettingsNowProvider)
              .withApp(pkg, dailyLimitDefaultMinutes),
        ),
      ),
    );
  }
}

class _MinutesStepper extends StatelessWidget {
  const _MinutesStepper({
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  final int value;
  final Color accent;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final step = value >= 120 ? 15 : dailyLimitStep;
    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.dailyLimitPerDay,
            style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
        ),
        IconButton(
          onPressed: value > dailyLimitMinMinutes
              ? () => onChanged(value - step)
              : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          color: accent,
          visualDensity: VisualDensity.compact,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 96),
          child: Text(
            _minutes(l10n, value),
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: value < dailyLimitMaxMinutes
              ? () => onChanged(value + step)
              : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
          color: accent,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

/// Every app a launcher shows that has no limit yet, most used today
/// first.
class _AddAppSheet extends ConsumerStatefulWidget {
  const _AddAppSheet({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  ConsumerState<_AddAppSheet> createState() => _AddAppSheetState();
}

class _AddAppSheetState extends ConsumerState<_AddAppSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      final value = _search.text.trim();
      if (value != _query) setState(() => _query = value);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final apps = ref.watch(launchableAppsProvider).value;
    final usage = ref.watch(dailyLimitUsageProvider).value?.apps ?? const {};
    final limited = ref.watch(dailyLimitSettingsNowProvider).apps;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, controller) {
        final children = <Widget>[
          const SizedBox(height: AppSpacing.sm),
          PremiumSearchField(
            controller: _search,
            hintText: l10n.salahLockAppsSearch,
          ),
          const SizedBox(height: AppSpacing.sm),
        ];
        if (apps == null) {
          children.add(PremiumLoadingCard(accentColor: tokens.warningColor));
        } else {
          final q = _query.toLowerCase();
          final list =
              <AppUsage>[
                for (final a in apps)
                  if (!limited.containsKey(a.packageName) &&
                      (q.isEmpty || a.label.toLowerCase().contains(q)))
                    a,
              ]..sort((a, b) {
                final byUse = (usage[b.packageName] ?? 0).compareTo(
                  usage[a.packageName] ?? 0,
                );
                return byUse != 0
                    ? byUse
                    : a.label.toLowerCase().compareTo(b.label.toLowerCase());
              });
          if (list.isEmpty) {
            children.add(
              PremiumEmptyState(
                icon: Icons.apps_rounded,
                title: l10n.salahLockAppsEmpty,
                body: l10n.dailyLimitAddHint,
              ),
            );
          }
          for (final app in list) {
            final used = usage[app.packageName] ?? 0;
            children.add(
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: AppIconImage(packageName: app.packageName),
                title: Text(app.label),
                subtitle: used >= 60000
                    ? Text(
                        l10n.dailyLimitUsedToday(_minutes(l10n, used ~/ 60000)),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      )
                    : null,
                trailing: Icon(Icons.add_rounded, color: tokens.warningColor),
                onTap: () {
                  widget.onPick(app.packageName);
                  Navigator.of(context).pop();
                },
              ),
            );
          }
        }
        return PremiumBottomSheet(
          controller: controller,
          title: l10n.dailyLimitAddApp,
          subtitle: l10n.dailyLimitAddHint,
          children: children,
        );
      },
    );
  }
}

/// The daily limits line on the Time tab; opens the settings page.
class DailyLimitsTimeCard extends ConsumerWidget {
  const DailyLimitsTimeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(dailyLimitSettingsNowProvider);
    final count = settings.apps.length + (settings.total == null ? 0 : 1);
    final line = !settings.on || count == 0
        ? l10n.dailyLimitCardOff
        : l10n.dailyLimitCardOn(focusDigits(l10n, count));
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const DailyLimitsScreen()),
      ),
      child: Row(
        children: [
          Icon(Icons.hourglass_bottom_rounded, color: tokens.warningColor),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.dailyLimitTitle,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  line,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
        ],
      ),
    );
  }
}
