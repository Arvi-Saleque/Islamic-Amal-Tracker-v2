import '../../app_update/app_update_prompt.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';

import 'providers/home_smart_context_provider.dart';
import 'providers/home_dashboard_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../widgets/application/reliability_prompt.dart';
import '../../widgets/presentation/reliability_prompt_sheet.dart';
import '../../day_planner/presentation/widgets/home_planner_card.dart';
import 'home_showcase.dart';
import 'widgets/home_continue_today_card.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_progress_card.dart';
import 'widgets/home_alert_cards.dart';
import '../../challenge/presentation/amal_challenge_card.dart';
import '../../whats_new/whats_new.dart';
import '../../whats_new/whats_new_dialog.dart';
import 'widgets/home_prayer_focus_card.dart';
import 'widgets/home_quick_actions_row.dart';
import '../../challenge/presentation/challenge_habits_screen.dart';

/// Premium Islamic daily dashboard — the main Today screen.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// This page holds [WhatsNewGate] while the "what's new" popup is due.
  bool _holdingWhatsNew = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handleHomeShowcaseStart();
      _startUpPrompts();
    });
  }

  @override
  void dispose() {
    _releaseWhatsNew();
    super.dispose();
  }

  void _releaseWhatsNew() {
    if (!_holdingWhatsNew) return;
    _holdingWhatsNew = false;
    WhatsNewGate.release();
  }

  /// One start-up popup at a time, after the home tour: a newer version on
  /// Google Play first; then, once per release (after an update or a fresh
  /// install), the "what's new" popup; otherwise the reliability prompt,
  /// once per installed version (and after a "Later" snooze runs out), which
  /// asks widget and prayer-reminder users for the settings that keep them
  /// on time while the app is closed.
  Future<void> _startUpPrompts() async {
    final whatsNew = await whatsNewDue();
    if (!mounted) return;
    if (whatsNew) {
      _holdingWhatsNew = true;
      WhatsNewGate.hold();
    }
    try {
      await _runStartUpPrompts(whatsNew);
    } finally {
      _releaseWhatsNew();
    }
  }

  Future<void> _runStartUpPrompts(bool whatsNew) async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    final tours = ref.read(showcaseTourControllerProvider);
    final tourDone = await tours.storage.isTourCompleted(ShowcaseTourId.home);
    if (!mounted) return;
    if (!tourDone) {
      // A fresh install: the "what's new" popup comes right after the tour
      // (it waits at most 10 minutes, then the next start shows it).
      if (!whatsNew || !tours.enableAutoStart) return;
      var finished = true;
      await tours
          .whenFinished(ShowcaseTourId.home)
          .timeout(
            const Duration(minutes: 10),
            onTimeout: () {
              finished = false;
            },
          );
      if (!finished || !mounted) return;
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
    }
    // A newer version on Google Play: asked first, and nothing else today.
    if (await maybePromptAppUpdate(context)) return;
    if (!mounted) return;
    // Amal Challenge 2 is over: which amal to keep, once (the owner,
    // 2026-12-25).
    if (await maybeShowChallengeHabits(context, ref)) return;
    if (!mounted) return;
    if (whatsNew) {
      // Nothing else in the same start: the reliability prompt comes next
      // time.
      await showWhatsNewDialog(context);
      return;
    }
    final show = await ref
        .read(reliabilityPromptCoordinatorProvider)
        .shouldShow(ReliabilityPromptTrigger.appStart);
    if (!show || !mounted) return;
    await showReliabilityPromptSheet(context, ref);
  }

  void _handleHomeShowcaseStart() {
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = HomeShowcase.config(context);

    if (pendingReplay == ShowcaseTourId.home) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (
      previous,
      next,
    ) {
      if (next == ShowcaseTourId.home) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _handleHomeShowcaseStart();
        });
      }
    });

    final bottomPad = MediaQuery.paddingOf(context).bottom + AppSpacing.md;
    final tokens = context.tokens;

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
        ref.invalidate(homeSmartContextProvider);
        ref.invalidate(homeOverallProgressProvider);
        ref.invalidate(homePrayerSummaryProvider);
        ref.invalidate(homeAmalSummaryProvider);
        ref.invalidate(homeDhikrSummaryProvider);
        ref.invalidate(yesterdayProgressProvider);
        ref.invalidate(homePrayerHeroProvider);
      },
      bottomPadding: bottomPad,
      children: [
        // ── Greeting + Cover image ────────────────────────────────────────
        const HomeHeader(),
        const SizedBox(height: AppSpacing.md),

        // ── Alert Cards ───────────────────────────────────────────────────
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            children: [
              HomePermissionAlertCard(),
              HomeSignInAlertCard(),
              AmalChallengeCard(),
              HomeTutorialAlertCard(),
            ],
          ),
        ),

        // ── Prayer focus hero (prominent) ─────────────────────────────────
        HomeShowcase.buildTarget(
          context,
          stepIndex: 1,
          child: const HomePrayerFocusCard(),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        const SizedBox(height: AppSpacing.md),

        // ── My Day: the block running now, or the next one ─────────────────
        const HomePlannerCard(),

        HomeShowcase.buildTarget(
          context,
          stepIndex: 2,
          child: const HomeContinueTodayCard(),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        const SizedBox(height: AppSpacing.md),

        // ── Today's Progress (3 mini arc rings) ─────────────────────────────
        HomeShowcase.buildTarget(
          context,
          stepIndex: 3,
          child: const HomeHeroProgressCard(),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        const SizedBox(height: AppSpacing.lg),

        // ── Quick Access (Reading, Dua, Reflection, Stats) ─────────────────
        HomeShowcase.buildTarget(
          context,
          stepIndex: 4,
          child: const HomeQuickActionsRow(),
          borderRadius: BorderRadius.circular(
            tokens.cardRadius,
          ), // Or leave null
        ),
      ],
    );
  }
}
