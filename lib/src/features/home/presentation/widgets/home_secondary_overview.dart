import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/today_dashboard_providers.dart';
import 'home_section_header.dart';

/// 2-column compact grid for Reading, Dua, Reflection and Reports sections.
/// Live counts are wired to existing providers where available; other cards
/// use a static "Tap to view" fallback.
class HomeSecondaryOverview extends ConsumerWidget {
  const HomeSecondaryOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final readingCount = ref
        .watch(readingCategoriesProvider)
        .asData
        ?.value
        .length;
    final duaCount = ref.watch(todayDuaCategoriesProvider).asData?.value.length;
    final gunahCount = ref.watch(gunahCategoriesProvider).asData?.value.length;

    String readingSubtitle() {
      if (readingCount == null) return l10n.homeTapToView;
      return l10n.homeReadingGroupsCount(readingCount);
    }

    String duaSubtitle() {
      if (duaCount == null) return l10n.homeTapToView;
      return l10n.homeDuaCategoriesCount(duaCount);
    }

    String reflectionSubtitle() {
      if (gunahCount == null) return l10n.homeTapToReflect;
      return gunahCount == 0
          ? l10n.homeAllClearLabel
          : l10n.homeReflectionEntriesCount(gunahCount);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: Icons.grid_view_rounded,
          label: l10n.homeOtherSectionsTitle,
          accent: tokens.textMuted,
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _SecondaryCard(
              icon: Icons.auto_stories_outlined,
              label: l10n.reading,
              subtitle: readingSubtitle(),
              accent: tokens.readingAccent,
              onTap: () => context.go('/reading'),
            ),
            _SecondaryCard(
              icon: Icons.menu_book_outlined,
              label: l10n.dua,
              subtitle: duaSubtitle(),
              accent: tokens.duaAccent,
              onTap: () => context.go('/dua'),
            ),
            _SecondaryCard(
              icon: Icons.shield_outlined,
              label: l10n.reflection,
              subtitle: reflectionSubtitle(),
              accent: tokens.reflectionAccent,
              onTap: () => context.go('/reflection'),
            ),
            _SecondaryCard(
              icon: Icons.insights_outlined,
              label: l10n.reports,
              subtitle: l10n.homeViewProgressLabel,
              accent: tokens.reportsAccent,
              onTap: () => context.go('/reports'),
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
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: accent,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
