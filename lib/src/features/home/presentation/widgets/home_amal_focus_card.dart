import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';
import 'home_mini_progress_bar.dart';
import 'home_section_header.dart';

/// Daily Amal priority card showing top 3 items and progress.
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

class _AmalCard extends StatelessWidget {
  const _AmalCard({required this.summary});

  final HomeAmalSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: tokens.amalAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(
            icon: Icons.checklist_rounded,
            label: 'Daily Amal',
            accent: tokens.amalAccent,
            trailing: _CompletionText(
              completed: summary.completed,
              total: summary.total,
              accent: tokens.amalAccent,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          HomeMiniProgressBar(
            progress: summary.progress,
            accent: tokens.amalAccent,
          ),
          const SizedBox(height: AppSpacing.md),
          if (summary.topItems.isNotEmpty) ...[
            for (var i = 0; i < summary.topItems.length; i++) ...[
              _AmalItemRow(
                item: summary.topItems[i],
                accent: tokens.amalAccent,
              ),
              if (i < summary.topItems.length - 1)
                const SizedBox(height: AppSpacing.xs),
            ],
            if (summary.total > 3) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                '+ ${summary.total - 3} more items',
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textMuted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ] else
            Text(
              'No daily amal items added yet',
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
        ],
      ),
    );
  }
}

class _AmalItemRow extends StatelessWidget {
  const _AmalItemRow({required this.item, required this.accent});

  final HomeAmalItem item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(
          item.isDone
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: item.isDone ? tokens.successColor : tokens.textMuted,
          size: AppIconSizes.sm,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            item.name,
            style: textTheme.bodySmall?.copyWith(
              color: item.isDone ? tokens.textSecondary : tokens.textPrimary,
              decoration: item.isDone ? TextDecoration.lineThrough : null,
              decorationColor: tokens.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _CompletionText extends StatelessWidget {
  const _CompletionText({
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

    return Text(
      '$completed/$total',
      style: textTheme.labelMedium?.copyWith(
        color: accent,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}
