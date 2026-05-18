import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/home_amal_focus_card.dart';
import 'widgets/home_dhikr_focus_card.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_progress_card.dart';
import 'widgets/home_insight_card.dart';
import 'widgets/home_prayer_focus_card.dart';
import 'widgets/home_quick_actions_row.dart';
import 'widgets/home_secondary_overview.dart';
import 'widgets/home_section_header.dart';

/// Premium Islamic daily dashboard — the main Today screen.
/// Thin orchestrator: assembles all home widgets in a scrollable scaffold.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return PremiumPageScaffold(
      children: [
        // ── Greeting + Date panel ─────────────────────────────────────────
        const HomeHeader(),
        const SizedBox(height: AppSpacing.lg),

        // ── Overall today progress ────────────────────────────────────────
        const HomeHeroProgressCard(),
        const SizedBox(height: AppSpacing.lg),

        // ── Priority section label ────────────────────────────────────────
        HomeSectionHeader(
          icon: Icons.star_rounded,
          label: l10n.homePriorityTodayTitle,
          accent: tokens.primaryAccent,
        ),
        const SizedBox(height: AppSpacing.sm),

        // ── Prayer focus card (most prominent) ────────────────────────────
        const HomePrayerFocusCard(),
        const SizedBox(height: AppSpacing.md),

        // ── Amal focus card ───────────────────────────────────────────────
        const HomeAmalFocusCard(),
        const SizedBox(height: AppSpacing.sm),

        // ── Dhikr focus card (tighter gap — Amal + Dhikr feel paired) ─────
        const HomeDhikrFocusCard(),
        const SizedBox(height: AppSpacing.lg),

        // ── Quick actions row ─────────────────────────────────────────────
        const HomeQuickActionsRow(),
        const SizedBox(height: AppSpacing.lg),

        // ── Secondary sections overview ───────────────────────────────────
        const HomeSecondaryOverview(),
        const SizedBox(height: AppSpacing.lg),

        // ── Daily insight card ────────────────────────────────────────────
        const HomeInsightCard(),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
