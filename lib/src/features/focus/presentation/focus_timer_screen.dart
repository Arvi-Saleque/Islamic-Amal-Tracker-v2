import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../domain/focus_timer.dart';
import 'focus_text.dart';
import 'focus_timer_controller.dart';

/// Opens the big timer of the running focus.
Future<void> showFocusTimerScreen(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const FocusTimerScreen(),
    ),
  );
}

class FocusTimerScreen extends ConsumerStatefulWidget {
  const FocusTimerScreen({super.key});

  @override
  ConsumerState<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends ConsumerState<FocusTimerScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      final timer = ref.read(focusTimerProvider);
      if (timer != null && timer.isFinished(_now)) {
        unawaited(_finished());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  bool _closing = false;

  Future<void> _finished() async {
    if (_closing) return;
    _closing = true;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final timer = ref.read(focusTimerProvider);
    final seconds = timer?.focusSeconds(_now) ?? 0;
    await ref.read(focusTimerProvider.notifier).reconcile();
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          seconds < focusMinimumSeconds
              ? l10n.focusTooShort
              : l10n.focusSaved(focusDuration(l10n, seconds)),
        ),
      ),
    );
  }

  Future<void> _stop({required bool discard}) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(
          discard ? l10n.focusDiscardConfirm : l10n.focusStopConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(discard ? l10n.focusDiscard : l10n.focusStop),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _closing = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final saved = await ref
        .read(focusTimerProvider.notifier)
        .stop(discard: discard);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (!discard) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            saved == null
                ? l10n.focusTooShort
                : l10n.focusSaved(focusDuration(l10n, saved)),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final timer = ref.watch(focusTimerProvider);

    if (timer == null) {
      return Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(title: Text(l10n.focusTitle)),
        body: Center(child: Text(l10n.focusNoneRunning)),
      );
    }

    final left = timer.secondsLeft(_now);
    final phase = timer.phaseAt(_now);
    final progress = timer.progress(_now);
    final paused = timer.isPaused;
    final focused = timer.focusSeconds(_now);
    final isBreak = phase != null && !phase.isWork;
    final accent = isBreak ? tokens.successColor : tokens.primaryAccent;
    final rounds = timer.pomodoro.normalized.rounds;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        title: Text(timer.link.label ?? l10n.focusTitle),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              Text(
                [
                  focusModeName(l10n, timer.mode),
                  if (phase != null) focusPhaseName(l10n, phase.kind),
                  if (phase != null)
                    l10n.focusRoundOf(
                      focusDigits(l10n, phase.round),
                      focusDigits(l10n, rounds),
                    ),
                ].join(' · '),
                style: textTheme.titleSmall?.copyWith(color: accent),
              ),
              const Spacer(),
              SizedBox(
                width: 240,
                height: 240,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress ?? (paused ? 0 : null),
                        strokeWidth: 10,
                        color: accent,
                        backgroundColor: tokens.progressTrack,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          focusClock(l10n, left ?? timer.runningSeconds(_now)),
                          style: textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                        Text(
                          paused
                              ? l10n.focusPaused
                              : left == null
                              ? l10n.focusElapsed
                              : l10n.focusRemaining,
                          style: textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                '${l10n.focusElapsed}: ${focusClock(l10n, focused)}',
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PremiumPillButton(
                    label: paused ? l10n.focusResume : l10n.focusPause,
                    leadingIcon: paused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    accentColor: accent,
                    onPressed: () => paused
                        ? ref.read(focusTimerProvider.notifier).resume()
                        : ref.read(focusTimerProvider.notifier).pause(),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  PremiumPillButton(
                    label: l10n.focusStop,
                    leadingIcon: Icons.stop_rounded,
                    accentColor: tokens.dangerColor,
                    onPressed: () => _stop(discard: false),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => _stop(discard: true),
                child: Text(l10n.focusDiscard),
              ),
              if (timer.mode == FocusMode.block && timer.endAt != null)
                Text(
                  l10n.focusBlockUntil(
                    MaterialLocalizations.of(
                      context,
                    ).formatTimeOfDay(TimeOfDay.fromDateTime(timer.endAt!.toLocal())),
                  ),
                  style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
