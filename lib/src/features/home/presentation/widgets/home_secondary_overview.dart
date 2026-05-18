import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../presentation/providers/today_dashboard_providers.dart';

/// 2-column compact grid for Reading, Dua, and Reflection sections.
class HomeSecondaryOverview extends ConsumerWidget {
  const HomeSecondaryOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final readingCategories = ref.watch(readingCategoriesProvider);
    final duaCategories = ref.watch(todayDuaCategoriesProvider);
    final reflectionCategories = ref.watch(gunahCategoriesProvider);

    final readingCount = readingCategories.asData?.value.length;
    final duaCount = duaCategories.asData?.value.length;
    final reflectionCount = reflectionCategories.asData?.value.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'More Sections',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: tokens.textMuted,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SecondaryCard(
                icon: Icons.auto_stories_outlined,
                label: 'Reading',
                subtitle: readingCount != null
                    ? '$readingCount group${readingCount == 1 ? '' : 's'}'
                    : 'Tap to view',
                accent: tokens.readingAccent,
                onTap: () => context.go('/reading'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _SecondaryCard(
                icon: Icons.menu_book_outlined,
                label: 'Dua',
                subtitle: duaCount != null
                    ? '$duaCount categor${duaCount == 1 ? 'y' : 'ies'}'
                    : 'Tap to view',
                accent: tokens.duaAccent,
                onTap: () => context.go('/dua'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SecondaryCard(
                icon: Icons.shield_outlined,
                label: 'Reflection',
                subtitle: reflectionCount != null
                    ? '$reflectionCount group${reflectionCount == 1 ? '' : 's'}'
                    : 'Tap to view',
                accent: tokens.reflectionAccent,
                onTap: () => context.go('/reflection'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _SecondaryCard(
                icon: Icons.insights_outlined,
                label: 'Reports',
                subtitle: 'View progress',
                accent: tokens.reportsAccent,
                onTap: () => context.go('/reports'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SecondaryCard extends StatelessWidget {
  const _SecondaryCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;

    return PremiumCard(
      accent: accent,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(
            icon: icon,
            accent: accent,
            size: AppIconSizes.action,
            iconSize: AppIconSizes.md,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              fontSize: 11,
              height: AppLineHeights.compact,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
