import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../focus/presentation/focus_text.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../prayer/presentation/jamaah_times_screen.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import '../domain/focus_lock.dart';
import '../domain/salah_lock.dart';
import 'salah_lock_providers.dart';
import 'strict_widgets.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import 'strict_showcase.dart';

/// Salah lock settings (phase 5a): master switch, the two permissions,
/// each prayer's range and the locked apps.
class SalahLockScreen extends ConsumerStatefulWidget {
  const SalahLockScreen({super.key});

  @override
  ConsumerState<SalahLockScreen> createState() => _SalahLockScreenState();
}

class _SalahLockScreenState extends ConsumerState<SalahLockScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        startShowcaseTour(
          context,
          ref,
          StrictShowcase.config(context, ShowcaseTourId.salahLock),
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
    // Back from a settings page: read both permissions again.
    if (state == AppLifecycleState.resumed) {
      refreshStrictPermissions(ref);
    }
  }

  Future<void> _save(SalahLockSettings settings) =>
      saveSalahLockSettings(ref, settings);

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next != ShowcaseTourId.salahLock) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          startShowcaseTour(
            context,
            ref,
            StrictShowcase.config(context, ShowcaseTourId.salahLock),
          );
        }
      });
    });
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(salahLockSettingsNowProvider);
    final granted = ref.watch(strictPermissionsGrantedProvider);
    final ranges = ref.watch(salahLockTodayRangesProvider).value ?? const {};
    final today = ref.watch(todayDateProvider);
    final paused = settings.isPausedOn(today);

    return SettingsDetailScaffold(
      // The lock's tour reaches rows below the screen.
      cacheExtent: 4000,
      title: l10n.salahLockTitle,
      subtitle: l10n.salahLockSubtitle,
      icon: Icons.mosque_rounded,
      accent: tokens.prayerAccent,
      children: [
        StrictShowcase.target(
          context,
          ShowcaseTourId.salahLock,
          StrictTourStep.intro,
          PremiumCard(
            accent: tokens.prayerAccent,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.salahLockIntro,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: settings.on,
                  activeThumbColor: tokens.prayerAccent,
                  title: Text(
                    l10n.salahLockMasterSwitch,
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
                // Days off (e.g. menses): pause through a day, or resume.
                if (settings.on) ...[
                  const SizedBox(height: AppSpacing.sm),
                  if (paused)
                    Row(
                      children: [
                        Icon(
                          Icons.pause_circle_rounded,
                          color: tokens.warningColor,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.salahLockPausedUntil(
                              MaterialLocalizations.of(
                                context,
                              ).formatMediumDate(
                                DateTime.parse(settings.pausedUntil!),
                              ),
                            ),
                            style: textTheme.bodyMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () => _save(settings.pausedThrough(null)),
                          child: Text(l10n.salahLockResume),
                        ),
                      ],
                    )
                  else
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: PopupMenuButton<int>(
                        tooltip: l10n.salahLockPause,
                        onSelected: (days) => _save(
                          settings.pausedThrough(
                            DateTime(
                              today.year,
                              today.month,
                              today.day + days - 1,
                            ),
                          ),
                        ),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 1,
                            child: Text(l10n.salahLockPauseToday),
                          ),
                          for (final days in const [3, 7])
                            PopupMenuItem(
                              value: days,
                              child: Text(
                                l10n.salahLockPauseDays(
                                  focusDigits(l10n, days),
                                ),
                              ),
                            ),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.pause_rounded,
                                color: tokens.prayerAccent,
                                size: 20,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                l10n.salahLockPause,
                                style: textTheme.labelLarge?.copyWith(
                                  color: tokens.prayerAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Text(
                    l10n.salahLockExcusedHint,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        StrictShowcase.target(
          context,
          ShowcaseTourId.salahLock,
          StrictTourStep.permissions,
          StrictPermissionSection(accent: tokens.prayerAccent),
        ),
        const SizedBox(height: AppSpacing.sm),
        StrictDndTile(
          value: settings.dnd,
          accent: tokens.prayerAccent,
          onChanged: (on) => _save(settings.copyWith(dnd: on)),
        ),
        const SizedBox(height: AppSpacing.lg),
        StrictShowcase.target(
          context,
          ShowcaseTourId.salahLock,
          StrictTourStep.when,
          PremiumSectionTitle(label: l10n.salahLockPrayersTitle),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final prayer in salahLockPrayers) ...[
          _PrayerRuleCard(
            prayer: prayer,
            rule: settings.ruleOf(prayer),
            today: ranges[prayer],
            onChanged: (rule) => _save(settings.withRule(prayer, rule)),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.md),
        PremiumSectionTitle(label: l10n.salahLockAppsTitle),
        const SizedBox(height: AppSpacing.sm),
        StrictShowcase.target(
          context,
          ShowcaseTourId.salahLock,
          StrictTourStep.apps,
          StrictLockedAppsCard(
            blockedProvider: salahLockBlockedProvider,
            choiceProvider: salahLockAppsProvider,
            accent: tokens.prayerAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.focusLockDifficultyTitle),
        const SizedBox(height: AppSpacing.sm),
        StrictShowcase.target(
          context,
          ShowcaseTourId.salahLock,
          StrictTourStep.difficulty,
          StrictDifficultyPicker(
            value: settings.difficulty,
            accent: tokens.prayerAccent,
            levels: const [StrictDifficulty.medium, StrictDifficulty.hard],
            mediumRule: l10n.salahLockUnlockRule,
            onChanged: (d) => _save(settings.copyWith(difficulty: d)),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumInfoStrip(
          icon: Icons.phone_android_rounded,
          accent: tokens.textMuted,
          child: Text(l10n.salahLockPhoneOnly, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _PrayerRuleCard extends ConsumerWidget {
  const _PrayerRuleCard({
    required this.prayer,
    required this.rule,
    required this.today,
    required this.onChanged,
  });

  final String prayer;
  final SalahLockRule rule;
  final SalahLockWindow? today;
  final ValueChanged<SalahLockRule> onChanged;

  String _offsetLabel(AppLocalizations l10n, int offset) {
    if (offset == 0) return l10n.salahLockOffsetAt;
    final m = focusDigits(l10n, offset.abs());
    return offset > 0
        ? l10n.salahLockOffsetAfter(m)
        : l10n.salahLockOffsetBefore(m);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final noJamaah =
        rule.anchor == SalahLockAnchor.jamaah &&
        ref.watch(salahLockHasJamaahProvider(prayer)).value == false;
    final window = today;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      accent: rule.on ? tokens.prayerAccent : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      salahLockPrayerName(l10n, prayer),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (window != null)
                      Text(
                        l10n.salahLockTodayRange(
                          strictTime(context, window.start),
                          strictTime(context, window.end),
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: rule.on
                              ? tokens.textSecondary
                              : tokens.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: rule.on,
                activeThumbColor: tokens.prayerAccent,
                onChanged: (on) => onChanged(rule.copyWith(on: on)),
              ),
            ],
          ),
          if (rule.on) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PremiumSelectablePill(
                  label: l10n.salahLockFromStart,
                  selected: rule.anchor == SalahLockAnchor.start,
                  accent: tokens.prayerAccent,
                  dense: true,
                  onTap: () =>
                      onChanged(rule.copyWith(anchor: SalahLockAnchor.start)),
                ),
                PremiumSelectablePill(
                  label: l10n.salahLockFromJamaah,
                  selected: rule.anchor == SalahLockAnchor.jamaah,
                  accent: tokens.prayerAccent,
                  dense: true,
                  onTap: () =>
                      onChanged(rule.copyWith(anchor: SalahLockAnchor.jamaah)),
                ),
              ],
            ),
            if (noJamaah) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.salahLockNoJamaah,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.warningColor,
                ),
              ),
              const JamaahTimesLink(),
            ],
            const SizedBox(height: AppSpacing.sm),
            _Stepper(
              label: l10n.salahLockStarts,
              value: _offsetLabel(l10n, rule.startOffset),
              canDown: rule.startOffset > -60,
              canUp: rule.startOffset < 120,
              onDown: () => onChanged(
                rule.copyWith(
                  startOffset: (rule.startOffset - 5).clamp(-60, 120),
                ),
              ),
              onUp: () => onChanged(
                rule.copyWith(
                  startOffset: (rule.startOffset + 5).clamp(-60, 120),
                ),
              ),
            ),
            _Stepper(
              label: l10n.salahLockLength,
              value: l10n.salahLockMinutes(focusDigits(l10n, rule.length)),
              canDown: rule.length > 5,
              canUp: rule.length < 180,
              onDown: () => onChanged(
                rule.copyWith(length: (rule.length - 5).clamp(5, 180)),
              ),
              onUp: () => onChanged(
                rule.copyWith(length: (rule.length + 5).clamp(5, 180)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.canDown,
    required this.canUp,
    required this.onDown,
    required this.onUp,
  });

  final String label;
  final String value;
  final bool canDown;
  final bool canUp;
  final VoidCallback onDown;
  final VoidCallback onUp;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
        ),
        IconButton(
          onPressed: canDown ? onDown : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          color: tokens.prayerAccent,
          visualDensity: VisualDensity.compact,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 96),
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: canUp ? onUp : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
          color: tokens.prayerAccent,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

/// The salah lock line on the Time tab: state and the next lock; opens the
/// settings page. Android only.
class SalahLockTimeCard extends ConsumerWidget {
  const SalahLockTimeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(salahLockSettingsNowProvider);
    final windows = ref.watch(salahLockWindowsProvider).value ?? const [];
    final now = DateTime.now();
    final next = windows.where((w) => w.end.isAfter(now)).firstOrNull;
    final String line;
    if (!settings.on) {
      line = l10n.salahLockCardOff;
    } else if (next != null) {
      line = l10n.salahLockCardNext(
        next.start.isAfter(now) ? strictTime(context, next.start) : '…',
      );
    } else {
      line = l10n.salahLockCardOn;
    }
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SalahLockScreen())),
      child: Row(
        children: [
          Icon(Icons.mosque_rounded, color: tokens.prayerAccent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.salahLockTitle,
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
