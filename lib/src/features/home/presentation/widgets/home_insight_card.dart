import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/home_insight_provider.dart';

/// Rotating daily Islamic quote / reminder card.
class HomeInsightCard extends ConsumerWidget {
  const HomeInsightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final quote = ref.watch(homeInsightProvider);

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Icon(
                Icons.format_quote_rounded,
                color: tokens.reportsAccent,
                size: AppIconSizes.lg,
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Reminder',
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.reportsAccent,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  quote.text,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: AppLineHeights.comfortable,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  quote.source,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.reportsAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
