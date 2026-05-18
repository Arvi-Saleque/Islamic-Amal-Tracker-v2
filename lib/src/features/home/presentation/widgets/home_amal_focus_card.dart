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

/// Daily Amal focus card — progress bar, summary row, pending item preview.
class HomeAmalFocusCard extends ConsumerWidget {
  const HomeAmalFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final amalAsync = ref.watch(homeAmalSummaryProvider);

    return amalAsync.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.amalAccent),
      error: (e, _) => PremiumErrorCard(message: e.toString()),
      data: (summary) => _AmalCard(summary: summary),
    );
  }
}

// ─── Root card ────────────────────────────────────────────────────────────────

class _AmalCard extends StatelessWidget {
  const _AmalCard({required this.summary});

  final HomeAmalSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return PremiumCard(
      accent: tokens.amalAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(
            icon: Icons.checklist_outlined,
            label: l10n.homeDailyAmalTitle,
            accent: tokens.amalAccent,
            trailing: _CompletionChip(
              completed: summary.completed,
              total: summary.total,
              accent: tokens.amalAccent,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          HomeMiniProgressBar(
            progress: summary.progress,
            accent: tokens.amalAccent,
            height: 8,
          ),
          if (summary.total > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            _SummaryRow(summary: summary),
            const SizedBox(height: AppSpacing.md),
            _ItemsPreview(summary: summary),
          ] else ...[
            const SizedBox(height: AppSpacing.md),
            const _EmptyState(),
          ],
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go('/amal'),
              style: TextButton.styleFrom(
                foregroundColor: tokens.amalAccent,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text('${l10n.homeOpenDailyAmal} →'),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Completion chip ("6/10") ─────────────────────────────────────────────────

class _CompletionChip extends StatelessWidget {
  const _CompletionChip({
    required this.completed,
    required this.total,
    required this.accent,
  });

  final int completed;
  final int total;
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
        '$completed/$total',
        style: textTheme.labelMedium?.copyWith(
          color: accent,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ─── Summary row ("6 completed • 2 partial • 2 pending") ─────────────────────

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.summary});

  final HomeAmalSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall;

    return Row(
      children: [
        Text(
          '${summary.completed} ${l10n.homeCompletedTargets}',
          style: style?.copyWith(color: tokens.successColor),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text('•', style: style?.copyWith(color: tokens.dividerColor)),
        ),
        Text(
          '${summary.partial} partial',
          style: style?.copyWith(color: tokens.warningColor),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text('•', style: style?.copyWith(color: tokens.dividerColor)),
        ),
        Text(
          '${summary.pending} ${l10n.homePendingItems}',
          style: style?.copyWith(color: tokens.textMuted),
        ),
      ],
    );
  }
}

// ─── Items preview ────────────────────────────────────────────────────────────

class _ItemsPreview extends StatelessWidget {
  const _ItemsPreview({required this.summary});

  final HomeAmalSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    // All items completed for today
    if (summary.topItems.isEmpty) {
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
              l10n.homeAllAmalCompleted,
              style: textTheme.bodySmall?.copyWith(color: tokens.successColor),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < summary.topItems.length; i++) ...[
          _AmalItemRow(item: summary.topItems[i]),
          if (i < summary.topItems.length - 1)
            const SizedBox(height: AppSpacing.xs),
        ],
        if (summary.extraPendingCount > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '+ ${summary.extraPendingCount} more pending',
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Item row ─────────────────────────────────────────────────────────────────

class _AmalItemRow extends StatelessWidget {
  const _AmalItemRow({required this.item});

  final HomeAmalItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final icon = item.isPartial
        ? Icons.timelapse_rounded
        : Icons.radio_button_unchecked;
    final iconColor = item.isPartial ? tokens.warningColor : tokens.textMuted;

    return Row(
      children: [
        Icon(icon, color: iconColor, size: AppIconSizes.sm),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            item.name,
            style: textTheme.bodySmall?.copyWith(color: tokens.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (item.categoryName != null) ...[
          const SizedBox(width: AppSpacing.xs),
          _CategoryChip(name: item.categoryName!, accent: tokens.amalAccent),
        ],
      ],
    );
  }
}

// ─── Category chip ────────────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.name, required this.accent});

  final String name;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        name,
        style: textTheme.labelSmall?.copyWith(color: accent),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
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
        border: Border.all(color: tokens.amalAccent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.checklist_outlined,
                color: tokens.amalAccent,
                size: AppIconSizes.lg,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.homeDailyAmalTitle,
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
            'Create your first amal item to begin tracking your daily deeds.',
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.normal,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PremiumPillButton(
            label: l10n.homeAddFirstAmal,
            onPressed: () => context.go('/amal'),
            accentColor: tokens.amalAccent,
            leadingIcon: Icons.add_rounded,
          ),
        ],
      ),
    );
  }
}
