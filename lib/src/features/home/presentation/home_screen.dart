import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'providers/home_smart_context_provider.dart';
import 'providers/home_dashboard_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/home_continue_today_card.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_progress_card.dart';
import 'widgets/home_prayer_focus_card.dart';
import 'widgets/home_quick_actions_row.dart';

/// Premium Islamic daily dashboard — the main Today screen.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bottomPad = MediaQuery.paddingOf(context).bottom + AppSpacing.md;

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
      children: const [
        // ── Greeting + Cover image ────────────────────────────────────────
        HomeHeader(),
        SizedBox(height: AppSpacing.md),

        // ── Prayer focus hero (prominent) ─────────────────────────────────
        HomePrayerFocusCard(),
        SizedBox(height: AppSpacing.md),

        HomeContinueTodayCard(),
        SizedBox(height: AppSpacing.md),

        // ── Today's Progress (3 mini arc rings) ─────────────────────────────
        HomeHeroProgressCard(),
        SizedBox(height: AppSpacing.lg),

        // ── Quick Access (Reading, Dua, Reflection, Stats) ─────────────────
        HomeQuickActionsRow(),
      ],
    );
  }
}
