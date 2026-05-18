import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'home_section_header.dart';

class HomeQuickActionsRow extends StatelessWidget {
  const HomeQuickActionsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final actions = [
      _QuickAction(
        icon: Icons.menu_book_rounded,
        label: l10n.reading,
        route: '/reading',
        accent: tokens.readingAccent,
      ),
      _QuickAction(
        icon: Icons.volunteer_activism_rounded,
        label: l10n.dua,
        route: '/dua',
        accent: tokens.duaAccent,
      ),
      _QuickAction(
        icon: Icons.edit_note_rounded,
        label: l10n.reflection,
        route: '/reflection',
        accent: tokens.reflectionAccent,
      ),
      _QuickAction(
        icon: Icons.insights_rounded,
        label: l10n.homeStatsShortcut,
        route: '/stats',
        accent: tokens.reportsAccent,
      ),
    ];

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
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                _QuickAccessPill(
                  action: actions[i],
                  onTap: () => context.go(actions[i].route),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickAction {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.route,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String route;
  final Color accent;
}

class _QuickAccessPill extends StatelessWidget {
  const _QuickAccessPill({required this.action, required this.onTap});

  final _QuickAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.pill);
    final chipColor = Color.alphaBlend(
      action.accent.withValues(alpha: 0.08),
      tokens.homeChipBackground,
    );

    return Material(
      color: chipColor,
      borderRadius: radius,
      shadowColor: tokens.shadowColor.withValues(alpha: 0.06),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          height: 48,
          constraints: const BoxConstraints(minWidth: 118),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: action.accent.withValues(alpha: 0.16)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: action.accent.withValues(alpha: 0.13),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  action.icon,
                  color: action.accent,
                  size: AppIconSizes.option,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  action.label,
                  style: textTheme.labelMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                    height: AppLineHeights.compact,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
