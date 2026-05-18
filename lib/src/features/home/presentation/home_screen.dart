import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/home_continue_today_card.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_progress_card.dart';
import 'widgets/home_insight_card.dart';
import 'widgets/home_prayer_focus_card.dart';
import 'widgets/home_quick_actions_row.dart';
import 'widgets/home_secondary_overview.dart';

/// Premium Islamic daily dashboard — the main Today screen.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PremiumPageScaffold(
      children: [
        // ── Greeting + Cover image + Date panel ───────────────────────────
        HomeHeader(),
        SizedBox(height: AppSpacing.lg),

        // ── Today's Progress (3 mini arc rings) ───────────────────────────
        HomeHeroProgressCard(),
        SizedBox(height: AppSpacing.lg),

        // ── Prayer focus card (dark green) ────────────────────────────────
        HomePrayerFocusCard(),
        SizedBox(height: AppSpacing.md),

        // ── Continue Today suggestion ──────────────────────────────────────
        HomeContinueTodayCard(),
        SizedBox(height: AppSpacing.lg),

        // ── Quick actions ─────────────────────────────────────────────────
        HomeQuickActionsRow(),
        SizedBox(height: AppSpacing.lg),

        // ── Secondary sections overview ───────────────────────────────────
        HomeSecondaryOverview(),
        SizedBox(height: AppSpacing.lg),

        // ── Daily insight card ────────────────────────────────────────────
        HomeInsightCard(),
        SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
