import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/home_continue_today_card.dart';
import 'widgets/home_date_panel.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_progress_card.dart';
import 'widgets/home_insight_card.dart';
import 'widgets/home_prayer_focus_card.dart';
import 'widgets/home_quick_actions_row.dart';

/// Premium Islamic daily dashboard — the main Today screen.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomPad = 96 + AppSpacing.xl + MediaQuery.paddingOf(context).bottom;

    return PremiumPageScaffold(
      bottomPadding: bottomPad,
      children: const [
        // ── Greeting + Cover image ────────────────────────────────────────
        HomeHeader(),
        SizedBox(height: AppSpacing.sm),
        HomeDatePanel(),
        SizedBox(height: AppSpacing.md),

        // ── Prayer focus hero (prominent) ─────────────────────────────────
        HomePrayerFocusCard(),
        SizedBox(height: AppSpacing.md),

        // ── Today's Progress (3 mini arc rings) ─────────────────────────────
        HomeHeroProgressCard(),
        SizedBox(height: AppSpacing.lg),

        // ── Continue Today suggestion ──────────────────────────────────────
        HomeContinueTodayCard(),
        SizedBox(height: AppSpacing.lg),

        // ── Quick Access (Reading, Dua, Reflection, Stats) ─────────────────
        HomeQuickActionsRow(),
        SizedBox(height: AppSpacing.lg),

        // ── Daily insight card ────────────────────────────────────────────
        HomeInsightCard(),
      ],
    );
  }
}
