import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';
import 'home_mini_progress_bar.dart';
import 'home_section_header.dart';

/// Dhikr priority card — count-forward, energetic but calm.
///
/// Personality: large "completed / target" counter display that makes the
/// running tally the centrepiece, differentiating it from the status-chip
/// layout of the Prayer card and the checkbox list of the Amal card.
class HomeDhikrFocusCard extends ConsumerWidget {
  const HomeDhikrFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final dhikrAsync = ref.watch(homeDhikrSummaryProvider);

    return dhikrAsync.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.dhikrAccent),
      error: (e, _) => PremiumErrorCard(message: e.toString()),
      data: (summary) => _DhikrCard(summary: summary),
    );
  }
}

// ─── Root card ────────────────────────────────────────────────────────────────

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({required this.summary});

  final HomeDhikrSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final countLabel = summary.totalItems == 0
        ? '—'
        : summary.totalCount > 0
        ? '${summary.completedCount} / ${summary.totalCount}'
        : '${summary.completedCount}';

    return PremiumCard(
      accent: tokens.dhikrAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────────────
          HomeSectionHeader(
            icon: Icons.repeat_rounded,
            label: l10n.homeDhikrTitle,
            accent: tokens.dhikrAccent,
            trailing: _CountChip(text: countLabel, accent: tokens.dhikrAccent),
          ),

          // ── Big count display (personality of this card) ──────────────────
          if (summary.totalItems > 0) ...[
            const SizedBox(height: AppSpacing.md),
            _BigCountDisplay(summary: summary),
          ],

          // ── Progress bar ──────────────────────────────────────────────────
          const SizedBox(height: AppSpacing.sm),
          HomeMiniProgressBar(
            progress: summary.progress,
            accent: tokens.dhikrAccent,
            height: 6,
          ),
          const SizedBox(height: AppSpacing.md),

          // ── Content varies by state ───────────────────────────────────────
          if (summary.totalItems == 0)
            const _EmptyState()
          else if (summary.allItemsCompleted)
            const _AllCompletedBanner()
          else
            _ActiveCountersPreview(
              items: summary.topActiveItems,
              accent: tokens.dhikrAccent,
            ),

          // ── Nav link ──────────────────────────────────────────────────────
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go('/dhikr'),
              style: TextButton.styleFrom(
                foregroundColor: tokens.dhikrAccent,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text('${l10n.homeOpenDhikr} →'),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Count chip in header ─────────────────────────────────────────────────────

class _CountChip extends StatelessWidget {
  const _CountChip({required this.text, required this.accent});

  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: textTheme.labelMedium?.copyWith(
          color: accent,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ─── Big count display ────────────────────────────────────────────────────────

/// Shows "240" (large, accented) / "500" (medium, muted) with labels below.
class _BigCountDisplay extends StatelessWidget {
  const _BigCountDisplay({required this.summary});

  final HomeDhikrSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Completed count
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${summary.completedCount}',
              style: textTheme.headlineLarge?.copyWith(
                color: tokens.dhikrAccent,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            Text(
              l10n.homeCompletedTargets,
              style: textTheme.labelSmall?.copyWith(color: tokens.textMuted),
            ),
          ],
        ),
        // Slash + target (only when a target is configured)
        if (summary.totalCount > 0) ...[
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.sm,
              right: AppSpacing.sm,
              bottom: AppSpacing.md,
            ),
            child: Text(
              '/',
              style: textTheme.headlineMedium?.copyWith(
                color: tokens.textMuted.withValues(alpha: 0.45),
                fontWeight: FontWeight.w300,
                height: 1.1,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${summary.totalCount}',
                style: textTheme.headlineMedium?.copyWith(
                  color: tokens.textMuted,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
              Text(
                'target',
                style: textTheme.labelSmall?.copyWith(color: tokens.textMuted),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ─── Active counters preview ──────────────────────────────────────────────────

class _ActiveCountersPreview extends StatelessWidget {
  const _ActiveCountersPreview({required this.items, required this.accent});

  final List<HomeDhikrItem> items;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _ActiveCounterStrip(item: items[i], accent: accent),
          if (i < items.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

/// A single dhikr counter strip: name + "N / M" + thin progress bar.
class _ActiveCounterStrip extends StatelessWidget {
  const _ActiveCounterStrip({required this.item, required this.accent});

  final HomeDhikrItem item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final effectiveAccent = item.isCompleted ? tokens.successColor : accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              item.isCompleted
                  ? Icons.check_circle_outline_rounded
                  : Icons.motion_photos_on_rounded,
              color: effectiveAccent,
              size: AppIconSizes.sm,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                item.name,
                style: textTheme.bodySmall?.copyWith(
                  color: item.isCompleted
                      ? tokens.textMuted
                      : tokens.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              item.targetCount > 0
                  ? '${item.completedCount} / ${item.targetCount}'
                  : '${item.completedCount}',
              style: textTheme.labelSmall?.copyWith(
                color: effectiveAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        HomeMiniProgressBar(
          progress: item.progress,
          accent: effectiveAccent,
          height: 4,
        ),
      ],
    );
  }
}

// ─── All completed banner ─────────────────────────────────────────────────────

class _AllCompletedBanner extends StatelessWidget {
  const _AllCompletedBanner();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(
          Icons.check_circle_outline_rounded,
          color: tokens.successColor,
          size: AppIconSizes.md,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'All dhikr completed for today — Alhamdulillah!',
            style: textTheme.bodySmall?.copyWith(color: tokens.successColor),
          ),
        ),
      ],
    );
  }
}

// ─── Empty state (0 items configured) ────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.dhikrAccent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.repeat_rounded,
                color: tokens.dhikrAccent,
                size: AppIconSizes.lg,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.homeDhikrTitle,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Start your first dhikr target to build a consistent remembrance habit.',
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.normal,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PremiumPillButton(
            label: l10n.homeAddFirstDhikr,
            onPressed: () => context.go('/dhikr'),
            accentColor: tokens.dhikrAccent,
            leadingIcon: Icons.add_rounded,
          ),
        ],
      ),
    );
  }
}
