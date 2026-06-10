import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/presentation/iam_showcase_scope.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/navigation/floating_bottom_nav_item.dart';
import '../../../shared/widgets/navigation/floating_notched_bottom_nav.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'section_page.dart';

/// The 4 primary tabs always visible in the bottom bar. A dedicated "More"
/// entry exposes the remaining sections via a polished bottom sheet so the
/// bar never feels cramped.
const _primarySections = <AppSection>[
  AppSection.today,
  AppSection.prayer,
  AppSection.amal,
  AppSection.dhikr,
];

const _moreSections = <AppSection>[
  AppSection.reading,
  AppSection.dua,
  AppSection.reflection,
  AppSection.stats,
  AppSection.reports,
  AppSection.friendSharing,
  AppSection.reminders,
  AppSection.routines,
  AppSection.settings,
];

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return IamShowcaseScope(
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: _PremiumBottomBar(
          navigationShell: navigationShell,
        ),
      ),
    );
  }
}

class _PremiumBottomBar extends StatelessWidget {
  const _PremiumBottomBar({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  int get _currentIndex => navigationShell.currentIndex;

  bool get _isOnMoreSection =>
      _moreSections.contains(AppSection.values[_currentIndex]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // If we are on a 'More' section, the 'More' tab (index 4) is active.
    final bottomNavIndex = _isOnMoreSection
        ? _primarySections.length
        : _primarySections.indexOf(AppSection.values[_currentIndex]);

    return FloatingNotchedBottomNav(
      currentIndex: bottomNavIndex == -1 ? 0 : bottomNavIndex,
      items: [
        for (final section in _primarySections)
          FloatingBottomNavItem(
            icon: section.icon,
            selectedIcon: section.selectedIcon,
            label: section.label(l10n),
            onTap: () => _goToSection(section),
          ),
        FloatingBottomNavItem(
          icon: Icons.grid_view_outlined,
          selectedIcon: Icons.grid_view_rounded,
          label: l10n.more,
          onTap: () => _openMoreSheet(context),
        ),
      ],
    );
  }

  void _goToSection(AppSection section) {
    final index = AppSection.values.indexOf(section);
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _openMoreSheet(BuildContext context) {
    final tokens = context.tokens;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.elevatedCardBackground.withValues(alpha: 0),
      isScrollControlled: true,
      builder: (sheetContext) => _MoreSheet(
        currentSection: AppSection.values[_currentIndex],
        onSelected: (section) {
          Navigator.of(sheetContext).pop();
          _goToSection(section);
        },
      ),
    );
  }
}

class _MoreSheet extends StatelessWidget {
  const _MoreSheet({required this.currentSection, required this.onSelected});

  final AppSection currentSection;
  final ValueChanged<AppSection> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return DraggableScrollableSheet(
      initialChildSize: AppSheetSizes.initial,
      maxChildSize: AppSheetSizes.max,
      minChildSize: AppSheetSizes.min,
      expand: false,
      builder: (context, scrollController) {
        return PremiumBottomSheet(
          controller: scrollController,
          title: l10n.moreSections,
          subtitle: l10n.moreSectionsSubtitle,
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: AppGridRatios.moreSheetTile,
              children: [
                for (final section in _moreSections)
                  _MoreSheetTile(
                    section: section,
                    isCurrent: section == currentSection,
                    onTap: () => onSelected(section),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MoreSheetTile extends StatelessWidget {
  const _MoreSheetTile({
    required this.section,
    required this.isCurrent,
    required this.onTap,
  });

  final AppSection section;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final accent = section.accentColor(tokens);

    return PremiumCard(
      onTap: onTap,
      selected: isCurrent,
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(
            icon: section.selectedIcon,
            accent: accent,
            size: AppIconSizes.action,
            iconSize: AppIconSizes.md,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            section.label(l10n),
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Flexible(
            child: Text(
              section.subtitle(l10n),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                height: AppLineHeights.compact,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
