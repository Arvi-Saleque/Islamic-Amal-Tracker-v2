import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme_tokens.dart';

/// Horizontal row of quick-action pill chips for fast section navigation.
class HomeQuickActionsRow extends StatelessWidget {
  const HomeQuickActionsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: tokens.textMuted,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              _ActionChip(
                icon: Icons.mosque_outlined,
                label: 'Log Prayer',
                accent: tokens.prayerAccent,
                onTap: () => context.go('/prayer'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.checklist_rounded,
                label: 'Log Amal',
                accent: tokens.amalAccent,
                onTap: () => context.go('/amal'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.repeat_rounded,
                label: 'Dhikr',
                accent: tokens.dhikrAccent,
                onTap: () => context.go('/dhikr'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.analytics_outlined,
                label: 'Stats',
                accent: tokens.reportsAccent,
                onTap: () => context.go('/stats'),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ActionChip(
                icon: Icons.auto_stories_outlined,
                label: 'Reading',
                accent: tokens.readingAccent,
                onTap: () => context.go('/reading'),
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

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppIconSizes.sm, color: accent),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
