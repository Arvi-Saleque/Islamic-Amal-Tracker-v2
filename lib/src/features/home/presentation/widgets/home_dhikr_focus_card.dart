import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';
import 'home_mini_progress_bar.dart';
import 'home_section_header.dart';

/// Dhikr priority card showing session count and progress.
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

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({required this.summary});

  final HomeDhikrSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final trailingText = summary.totalItems == 0
        ? 'No sessions'
        : '${summary.completedItems}/${summary.totalItems} sessions';

    return PremiumCard(
      accent: tokens.dhikrAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(
            icon: Icons.repeat_rounded,
            label: 'Dhikr',
            accent: tokens.dhikrAccent,
            trailing: Text(
              trailingText,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.dhikrAccent,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          HomeMiniProgressBar(
            progress: summary.progress,
            accent: tokens.dhikrAccent,
          ),
          const SizedBox(height: AppSpacing.md),
          if (summary.totalItems == 0)
            Text(
              'No dhikr items added yet',
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            )
          else
            _DhikrMetricsRow(summary: summary),
        ],
      ),
    );
  }
}

class _DhikrMetricsRow extends StatelessWidget {
  const _DhikrMetricsRow({required this.summary});

  final HomeDhikrSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        PremiumMetricChip(
          icon: Icons.check_circle_outline_rounded,
          label: 'Completed',
          value: '${summary.completedItems}/${summary.totalItems}',
          accent: tokens.dhikrAccent,
        ),
        if (summary.totalCount > 0)
          PremiumMetricChip(
            icon: Icons.tag_rounded,
            label: 'Count',
            value: '${summary.completedCount}/${summary.totalCount}',
            accent: tokens.dhikrAccent,
          ),
      ],
    );
  }
}
