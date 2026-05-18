import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';
import 'home_mini_progress_bar.dart';
import 'home_section_header.dart';

/// Most prominent card on the screen — shows all 5 prayer statuses.
class HomePrayerFocusCard extends ConsumerWidget {
  const HomePrayerFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final prayerAsync = ref.watch(homePrayerSummaryProvider);

    return prayerAsync.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.prayerAccent),
      error: (e, _) => PremiumErrorCard(message: e.toString()),
      data: (summary) => _PrayerCard(summary: summary),
    );
  }
}

class _PrayerCard extends StatelessWidget {
  const _PrayerCard({required this.summary});

  final HomePrayerSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: tokens.prayerAccent,
      glow: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(
            icon: Icons.mosque_outlined,
            label: 'Prayer',
            accent: tokens.prayerAccent,
            trailing: _CountBadge(
              text: '${summary.completed}/${summary.total}',
              accent: tokens.prayerAccent,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          HomeMiniProgressBar(
            progress: summary.progress,
            accent: tokens.prayerAccent,
          ),
          if (summary.prayers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final prayer in summary.prayers) _PrayerPill(item: prayer),
              ],
            ),
          ],
          if (summary.prayers.isEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'No prayer logs for today yet',
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrayerPill extends StatelessWidget {
  const _PrayerPill({required this.item});

  final HomePrayerItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final color = _statusColor(tokens, item.status);
    final icon = _statusIcon(item.status);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: color.withValues(alpha: 0.38),
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: color, size: AppIconSizes.md),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          item.name,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontSize: 10,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Color _statusColor(AppThemeTokens tokens, String status) {
    return switch (status) {
      'prayed' => tokens.successColor,
      'missed' => tokens.dangerColor,
      'kaza' => tokens.warningColor,
      'excused' => tokens.textMuted,
      _ => tokens.textMuted,
    };
  }

  IconData _statusIcon(String status) {
    return switch (status) {
      'prayed' => Icons.check_rounded,
      'missed' => Icons.close_rounded,
      'kaza' => Icons.schedule_rounded,
      'excused' => Icons.remove_rounded,
      _ => Icons.circle_outlined,
    };
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.text, required this.accent});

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
