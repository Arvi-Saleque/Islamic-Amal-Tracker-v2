import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'home_section_header.dart';

/// Horizontally scrollable row of pill action chips for fast navigation.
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
          icon: Icons.bolt_rounded,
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
              _PillChip(
                emoji: '📖',
                label: l10n.reading,
                onTap: () => context.go('/reading'),
                tokens: tokens,
              ),
              const SizedBox(width: AppSpacing.sm),
              _PillChip(
                emoji: '🤲',
                label: l10n.dua,
                onTap: () => context.go('/dua'),
                tokens: tokens,
              ),
              const SizedBox(width: AppSpacing.sm),
              _PillChip(
                emoji: '📝',
                label: l10n.reflection,
                onTap: () => context.go('/reflection'),
                tokens: tokens,
              ),
              const SizedBox(width: AppSpacing.sm),
              _PillChip(
                emoji: '📊',
                label: l10n.homeStatsShortcut,
                onTap: () => context.go('/stats'),
                tokens: tokens,
              ),
              const SizedBox(width: AppSpacing.sm),
              _PillChip(
                emoji: '🕌',
                label: l10n.prayer,
                onTap: () => context.go('/prayer'),
                tokens: tokens,
              ),
              const SizedBox(width: AppSpacing.sm),
              _PillChip(
                emoji: '☑️',
                label: l10n.amal,
                onTap: () => context.go('/amal'),
                tokens: tokens,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PillChip extends StatelessWidget {
  const _PillChip({
    required this.emoji,
    required this.label,
    required this.onTap,
    required this.tokens,
  });

  final String emoji;
  final String label;
  final VoidCallback onTap;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.pill);

    final shell = DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.homeChipBackground,
        borderRadius: radius,
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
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

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(borderRadius: radius, onTap: onTap, child: shell),
    );
  }
}
