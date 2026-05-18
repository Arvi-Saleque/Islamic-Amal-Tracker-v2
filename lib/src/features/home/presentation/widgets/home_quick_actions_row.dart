import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'home_section_header.dart';

/// Horizontally scrollable row of premium square action chips for fast
/// navigation to the main app sections.
class HomeQuickActionsRow extends StatelessWidget {
  const HomeQuickActionsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: Icons.bolt_outlined,
          label: l10n.homeQuickActionsTitle,
          accent: tokens.textMuted,
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          clipBehavior: Clip.none,
          child: Row(
            children: [
              _ActionChip(
                icon: Icons.mosque_outlined,
                label: l10n.prayer,
                accent: tokens.prayerAccent,
                onTap: () => context.go('/prayer'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.checklist_rounded,
                label: l10n.amal,
                accent: tokens.amalAccent,
                onTap: () => context.go('/amal'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.repeat_rounded,
                label: l10n.dhikr,
                accent: tokens.dhikrAccent,
                onTap: () => context.go('/dhikr'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.auto_stories_outlined,
                label: l10n.reading,
                accent: tokens.readingAccent,
                onTap: () => context.go('/reading'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.menu_book_outlined,
                label: l10n.dua,
                accent: tokens.duaAccent,
                onTap: () => context.go('/dua'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.analytics_outlined,
                label: l10n.homeStatsShortcut,
                accent: tokens.reportsAccent,
                onTap: () => context.go('/stats'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.lg);

    // DecoratedBox provides the visual card shell (background, border, shadow).
    // Material + InkWell layered on top deliver the ripple splash effect.
    final chipShell = DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: radius,
        border: Border.all(color: tokens.dividerColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SizedBox(
        width: 72,
        height: 72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: accent),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(borderRadius: radius, onTap: onTap, child: chipShell),
    );
  }
}
