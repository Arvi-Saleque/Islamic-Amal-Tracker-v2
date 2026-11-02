import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../routine_times/routine_times_providers.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import '../domain/focus_lock.dart';
import 'focus_lock_providers.dart';
import 'strict_widgets.dart';

/// Focus lock settings (phase 5b): master switch, the permissions, while a
/// focus timer runs, the routine times to lock, how hard "Open anyway" is
/// and the locked apps.
class FocusLockScreen extends ConsumerStatefulWidget {
  const FocusLockScreen({super.key});

  @override
  ConsumerState<FocusLockScreen> createState() => _FocusLockScreenState();
}

class _FocusLockScreenState extends ConsumerState<FocusLockScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshStrictPermissions(ref);
  }

  Future<void> _save(FocusLockSettings settings) =>
      saveFocusLockSettings(ref, settings);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final settings = ref.watch(focusLockSettingsNowProvider);
    final granted = ref.watch(strictPermissionsGrantedProvider);
    final times = ref.watch(visibleRoutineTimesProvider).value ?? const [];
    final today = ref.watch(todayDateProvider);
    final spans = ref.watch(focusLockTimeSpansProvider).value ?? const [];
    final todayOf = {
      for (final s in spans)
        if (s.day.isAtSameMomentAs(today)) s.key: s,
    };
    final rule = StrictUnlockRule.of(settings.difficulty);

    return SettingsDetailScaffold(
      title: l10n.focusLockTitle,
      subtitle: l10n.focusLockSubtitle,
      icon: Icons.center_focus_strong_rounded,
      accent: accent,
      children: [
        PremiumCard(
          accent: accent,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.focusLockIntro,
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
                  l10n.focusLockMasterSwitch,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onChanged: (on) => _save(settings.copyWith(on: on)),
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
        const SizedBox(height: AppSpacing.lg),
        StrictPermissionSection(accent: accent),
        const SizedBox(height: AppSpacing.sm),
        StrictDndTile(
          value: settings.dnd,
          accent: accent,
          onChanged: (on) => _save(settings.copyWith(dnd: on)),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.focusLockWhenTitle),
        const SizedBox(height: AppSpacing.sm),
        PremiumCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: settings.timer,
            activeThumbColor: accent,
            title: Text(l10n.focusLockTimer),
            subtitle: Text(
              l10n.focusLockTimerHint,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
            onChanged: (on) => _save(settings.copyWith(timer: on)),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.focusLockTimesHint,
          style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (times.isEmpty)
          Text(
            l10n.focusLockNoTimes,
            style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
          )
        else
          PremiumCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                for (final time in times)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: settings.times.contains(time.key.value),
                    activeThumbColor: accent,
                    title: Text(routineTimeName(l10n, time)),
                    subtitle: switch (todayOf[time.key.value]) {
                      final span? => Text(
                        l10n.salahLockTodayRange(
                          strictTime(context, span.start),
                          strictTime(context, span.end),
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                      null => null,
                    },
                    onChanged: (on) =>
                        _save(settings.withTime(time.key.value, on)),
                  ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.focusLockDifficultyTitle),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final d in StrictDifficulty.values)
              PremiumSelectablePill(
                label: switch (d) {
                  StrictDifficulty.soft => l10n.focusLockSoft,
                  StrictDifficulty.medium => l10n.focusLockMedium,
                },
                selected: settings.difficulty == d,
                accent: accent,
                onTap: () => _save(settings.copyWith(difficulty: d)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumInfoStrip(
          icon: Icons.lock_clock_rounded,
          accent: accent,
          child: Text(
            rule.needsSentence
                ? l10n.focusLockMediumRule
                : l10n.focusLockSoftRule,
            style: textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.salahLockAppsTitle),
        const SizedBox(height: AppSpacing.sm),
        StrictLockedAppsCard(
          blockedProvider: focusLockBlockedProvider,
          choiceProvider: focusLockAppsProvider,
          accent: accent,
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumInfoStrip(
          icon: Icons.phone_android_rounded,
          accent: tokens.textMuted,
          child: Text(l10n.focusLockPhoneOnly, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

/// The focus lock line on the Time tab: state and the next lock; opens the
/// settings page. Android only.
class FocusLockTimeCard extends ConsumerWidget {
  const FocusLockTimeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(focusLockSettingsNowProvider);
    final windows = ref.watch(focusLockWindowsProvider).value ?? const [];
    final now = DateTime.now();
    final running = windows
        .where((w) => !w.start.isAfter(now) && w.end.isAfter(now))
        .firstOrNull;
    final next = windows.where((w) => w.start.isAfter(now)).firstOrNull;
    final String line;
    if (!settings.on) {
      line = l10n.focusLockCardOff;
    } else if (running != null) {
      line = l10n.focusLockCardRunning(strictTime(context, running.end));
    } else if (next != null) {
      line = l10n.salahLockCardNext(strictTime(context, next.start));
    } else {
      line = l10n.salahLockCardOn;
    }
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const FocusLockScreen())),
      child: Row(
        children: [
          Icon(Icons.center_focus_strong_rounded, color: tokens.primaryAccent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.focusLockTitle,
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

/// "Focus lock in this time" in the routine time editor (Android only):
/// changes the setting at once.
class FocusLockTimeSwitch extends ConsumerWidget {
  const FocusLockTimeSwitch({required this.timeKey, super.key});

  /// `RoutineTimeKey.value` of the time.
  final String timeKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(focusLockSettingsNowProvider);
    final locked = settings.times.contains(timeKey);
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      value: locked,
      activeThumbColor: tokens.primaryAccent,
      secondary: Icon(
        Icons.center_focus_strong_rounded,
        color: tokens.primaryAccent,
      ),
      title: Text(l10n.focusLockInThisTime),
      subtitle: Text(
        settings.on ? l10n.focusLockInThisTimeHint : l10n.focusLockTurnOnFirst,
        style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
      ),
      onChanged: (on) {
        var next = settings.withTime(timeKey, on);
        // Picking a time turns the focus lock on.
        if (on && !next.on) next = next.copyWith(on: true);
        saveFocusLockSettings(ref, next);
      },
    );
  }
}
