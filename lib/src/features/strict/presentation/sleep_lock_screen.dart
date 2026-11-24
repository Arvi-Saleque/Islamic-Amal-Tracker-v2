import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import '../domain/focus_lock.dart';
import '../domain/sleep_lock.dart';
import 'sleep_lock_providers.dart';
import 'strict_widgets.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import 'strict_showcase.dart';

String _clock(BuildContext context, int minutes) =>
    AppTimeFormatter.formatTimeOfDay(
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      AppLocalizations.of(context).localeName,
    );

/// Sleep lock settings (phase 5c): master switch, permissions, Do Not
/// Disturb, start time, end (Fajr or a set time), difficulty and apps.
class SleepLockScreen extends ConsumerStatefulWidget {
  const SleepLockScreen({super.key});

  @override
  ConsumerState<SleepLockScreen> createState() => _SleepLockScreenState();
}

class _SleepLockScreenState extends ConsumerState<SleepLockScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        startShowcaseTour(
          context,
          ref,
          StrictShowcase.config(context, ShowcaseTourId.sleepLock),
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
    if (state == AppLifecycleState.resumed) refreshStrictPermissions(ref);
  }

  Future<void> _save(SleepLockSettings settings) =>
      saveSleepLockSettings(ref, settings);

  Future<int?> _pick(int minutes, String title) async {
    final picked = await AppTimePicker.show(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      title: title,
    );
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next != ShowcaseTourId.sleepLock) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          startShowcaseTour(
            context,
            ref,
            StrictShowcase.config(context, ShowcaseTourId.sleepLock),
          );
        }
      });
    });
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final settings = ref.watch(sleepLockSettingsNowProvider);
    final granted = ref.watch(strictPermissionsGrantedProvider);
    final preview = ref.watch(sleepLockPreviewProvider).value ?? const [];
    final now = DateTime.now();
    // Last night's window while it runs, else tonight's.
    final shown = preview.where((w) => w.end.isAfter(now)).firstOrNull;

    return SettingsDetailScaffold(
      // The lock's tour reaches rows below the screen.
      cacheExtent: 4000,
      title: l10n.sleepLockTitle,
      subtitle: l10n.sleepLockSubtitle,
      icon: Icons.bedtime_rounded,
      accent: accent,
      children: [
        StrictShowcase.target(
          context,
          ShowcaseTourId.sleepLock,
          StrictTourStep.intro,
          PremiumCard(
            accent: accent,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.sleepLockIntro,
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
                    l10n.sleepLockMasterSwitch,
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
          ShowcaseTourId.sleepLock,
          StrictTourStep.permissions,
          StrictPermissionSection(accent: accent),
        ),
        const SizedBox(height: AppSpacing.sm),
        StrictDndTile(
          value: settings.dnd,
          accent: accent,
          onChanged: (on) => _save(settings.copyWith(dnd: on)),
        ),
        const SizedBox(height: AppSpacing.lg),
        StrictShowcase.target(
          context,
          ShowcaseTourId.sleepLock,
          StrictTourStep.when,
          PremiumSectionTitle(label: l10n.focusLockWhenTitle),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.nights_stay_rounded, color: accent),
                title: Text(l10n.sleepLockStart),
                trailing: Text(
                  _clock(context, settings.start),
                  style: textTheme.titleMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () async {
                  final m = await _pick(settings.start, l10n.sleepLockStart);
                  if (m != null) await _save(settings.copyWith(start: m));
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.sleepLockEnd, style: textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PremiumSelectablePill(
                    label: l10n.sleepLockEndFajr,
                    selected: settings.endAtFajr,
                    accent: accent,
                    onTap: () => _save(settings.copyWith(endAtFajr: true)),
                  ),
                  PremiumSelectablePill(
                    label: settings.endAtFajr
                        ? l10n.sleepLockEndFixed
                        : _clock(context, settings.end),
                    selected: !settings.endAtFajr,
                    accent: accent,
                    onTap: () async {
                      final m = await _pick(settings.end, l10n.sleepLockEnd);
                      if (m != null) {
                        await _save(
                          settings.copyWith(endAtFajr: false, end: m),
                        );
                      }
                    },
                  ),
                ],
              ),
              if (shown != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.sleepLockRange(
                    strictTime(context, shown.start),
                    strictTime(context, shown.end),
                  ),
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.focusLockDifficultyTitle),
        const SizedBox(height: AppSpacing.sm),
        StrictShowcase.target(
          context,
          ShowcaseTourId.sleepLock,
          StrictTourStep.difficulty,
          StrictDifficultyPicker(
            value: settings.difficulty,
            accent: accent,
            onChanged: (d) => _save(settings.copyWith(difficulty: d)),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumSectionTitle(label: l10n.salahLockAppsTitle),
        const SizedBox(height: AppSpacing.sm),
        StrictShowcase.target(
          context,
          ShowcaseTourId.sleepLock,
          StrictTourStep.apps,
          StrictLockedAppsCard(
            blockedProvider: sleepLockBlockedProvider,
            choiceProvider: sleepLockAppsProvider,
            accent: accent,
          ),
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

/// The sleep lock line on the Time tab; opens the settings page.
class SleepLockTimeCard extends ConsumerWidget {
  const SleepLockTimeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(sleepLockSettingsNowProvider);
    final windows = ref.watch(sleepLockWindowsProvider).value ?? const [];
    final now = DateTime.now();
    final next = windows.where((w) => w.end.isAfter(now)).firstOrNull;
    final String line;
    if (!settings.on) {
      line = l10n.sleepLockCardOff;
    } else if (next != null) {
      line = !next.start.isAfter(now)
          ? l10n.focusLockCardRunning(strictTime(context, next.end))
          : l10n.sleepLockRange(
              strictTime(context, next.start),
              strictTime(context, next.end),
            );
    } else {
      line = l10n.salahLockCardOn;
    }
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SleepLockScreen())),
      child: Row(
        children: [
          Icon(Icons.bedtime_rounded, color: tokens.primaryAccent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.sleepLockTitle,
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
