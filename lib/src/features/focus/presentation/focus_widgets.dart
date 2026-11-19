import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../data/focus_timer_notifications.dart';
import 'focus_log_sheet.dart';
import 'focus_start_sheet.dart';
import 'focus_text.dart';
import 'focus_timer_controller.dart';
import 'focus_timer_screen.dart';

/// The routine page's focus row: start a focus (or open the running one),
/// today's focused time and the log.
class FocusBar extends ConsumerStatefulWidget {
  const FocusBar({super.key});

  @override
  ConsumerState<FocusBar> createState() => _FocusBarState();
}

class _FocusBarState extends ConsumerState<FocusBar> {
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _syncTicker(bool running) {
    if (running && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!running && _ticker != null) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(focusTimerOpenPendingProvider, (_, pending) {
      if (!pending) return;
      ref.read(focusTimerOpenPendingProvider.notifier).clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showFocusTimerScreen(context);
      });
    });
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final timer = ref.watch(focusTimerProvider);
    final today = ref.watch(todayDateProvider);
    final todaySeconds = ref.watch(focusSecondsByDayProvider)[today] ?? 0;
    _syncTicker(timer != null);
    final now = DateTime.now();

    final Widget main;
    if (timer != null) {
      final left = timer.secondsLeft(now);
      main = Expanded(
        child: PremiumCard(
          accent: tokens.primaryAccent,
          glow: !timer.isPaused,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          onTap: () => showFocusTimerScreen(context),
          child: Row(
            children: [
              Icon(
                timer.isPaused
                    ? Icons.pause_circle_rounded
                    : Icons.timer_rounded,
                color: tokens.primaryAccent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  timer.link.label ?? l10n.focusRunning,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                focusClock(l10n, left ?? timer.runningSeconds(now)),
                style: textTheme.titleMedium?.copyWith(
                  color: tokens.primaryAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      main = PremiumPillButton(
        label: l10n.focusStartFocus,
        leadingIcon: Icons.timer_outlined,
        accentColor: tokens.primaryAccent,
        onPressed: () => showFocusStartSheet(context),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          main,
          if (timer == null) const Spacer(),
          const SizedBox(width: AppSpacing.sm),
          TextButton.icon(
            onPressed: () => showFocusLogSheet(context),
            icon: const Icon(Icons.history_rounded, size: 18),
            label: Text(
              todaySeconds == 0
                  ? l10n.focusLog
                  : l10n.focusToday(focusDuration(l10n, todaySeconds)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A ▶ button that starts a focus for a task, goal or routine time.
class FocusPlayButton extends StatelessWidget {
  const FocusPlayButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: l10n.focusStartFocus,
      visualDensity: VisualDensity.compact,
      icon: Icon(
        Icons.play_circle_outline_rounded,
        color: context.tokens.primaryAccent,
      ),
      onPressed: onPressed,
    );
  }
}

/// Saves a timer that ran out or was stopped from the notification when the
/// app comes back, and opens the timer when its notification is tapped.
class FocusTimerListener extends ConsumerStatefulWidget {
  const FocusTimerListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<FocusTimerListener> createState() => _FocusTimerListenerState();
}

class _FocusTimerListenerState extends ConsumerState<FocusTimerListener>
    with WidgetsBindingObserver {
  static int _handled = 0;
  Timer? _check;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    focusTimerOpenRequests.addListener(_open);
    if (focusTimerOpenRequests.value != _handled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
    // A timer that ends while the app is open but the timer screen is not.
    _check = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && ref.read(focusTimerProvider) != null) {
        unawaited(ref.read(focusTimerProvider.notifier).reconcile());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    focusTimerOpenRequests.removeListener(_open);
    _check?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Buttons pressed on the notification while away.
      focusTimerChanges.value++;
    }
  }

  void _open() {
    final requested = focusTimerOpenRequests.value;
    if (!mounted || requested == _handled) return;
    _handled = requested;
    ref.read(focusTimerOpenPendingProvider.notifier).request();
    GoRouter.of(context).go('/routines');
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the timer loaded (and reconciled) for the whole app.
    ref.watch(focusTimerProvider);
    return widget.child;
  }
}
