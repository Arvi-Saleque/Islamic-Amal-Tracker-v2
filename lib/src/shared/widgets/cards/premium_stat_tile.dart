import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../indicators/premium_round_icon_badge.dart';
import 'premium_card.dart';

/// A small stat for half-width grids: icon and title on top, the value
/// below, an optional subtitle. Unlike [PremiumStatCard] (one row), long
/// titles and values never squeeze each other in a narrow column.
class PremiumStatTile extends StatelessWidget {
  const PremiumStatTile({
    required this.icon,
    required this.title,
    required this.value,
    super.key,
    this.subtitle,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String value;
  final String? subtitle;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumCard(
      accent: effectiveAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: icon,
                accent: effectiveAccent,
                size: 32,
                iconSize: 18,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: textTheme.titleLarge?.copyWith(
                color: effectiveAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
