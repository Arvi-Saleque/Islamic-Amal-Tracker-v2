import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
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
  AppSection.reports,
  AppSection.settings,
];

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: _PremiumBottomBar(
        navigationShell: navigationShell,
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
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg + 12),
            border: Border.all(color: tokens.outlineSubtle),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                for (final section in _primarySections)
                  Expanded(
                    child: _NavItem.section(
                      section: section,
                      isSelected:
                          AppSection.values[_currentIndex] == section,
                      onTap: () => _goToSection(section),
                    ),
                  ),
                Expanded(
                  child: _NavItem.custom(
                    icon: Icons.grid_view_rounded,
                    label: l10n.more,
                    accent: tokens.amal,
                    isSelected: _isOnMoreSection,
                    onTap: () => _openMoreSheet(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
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

class _NavItem extends StatelessWidget {
  const _NavItem.section({
    required AppSection this.section,
    required this.isSelected,
    required this.onTap,
  })  : _customIcon = null,
        _customLabel = null,
        _customAccent = null;

  const _NavItem.custom({
    required IconData icon,
    required String label,
    required Color accent,
    required this.isSelected,
    required this.onTap,
  })  : section = null,
        _customIcon = icon,
        _customLabel = label,
        _customAccent = accent;

  final AppSection? section;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? _customIcon;
  final String? _customLabel;
  final Color? _customAccent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final icon = _customIcon ?? (isSelected ? section!.selectedIcon : section!.icon);
    final label = _customLabel ?? section!.label(l10n);
    final accent = _customAccent ?? section!.accentColor(tokens);

    final iconColor = isSelected ? accent : colorScheme.onSurfaceVariant;
    final bgColor = isSelected
        ? accent.withValues(alpha: 0.12)
        : Colors.transparent;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg + 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppRadius.lg + 4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: iconColor,
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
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
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      maxChildSize: 0.85,
      minChildSize: 0.35,
      expand: false,
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg + 12),
            ),
            border: Border.all(color: tokens.outlineSubtle),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.outlineSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.moreSections,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.moreSectionsSubtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.25,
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
          ),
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
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final accent = section.accentColor(tokens);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg + 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isCurrent
              ? accent.withValues(alpha: 0.10)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg + 4),
          border: Border.all(
            color: isCurrent
                ? accent.withValues(alpha: 0.42)
                : tokens.outlineSubtle,
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.14),
                border: Border.all(color: accent.withValues(alpha: 0.30)),
              ),
              child: Icon(section.selectedIcon, color: accent, size: 20),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              section.label(l10n),
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Flexible(
              child: Text(
                section.subtitle(l10n),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.25,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
