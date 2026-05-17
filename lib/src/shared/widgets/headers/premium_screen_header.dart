import 'package:flutter/material.dart';
import '../indicators/premium_round_icon_badge.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumScreenHeader extends StatelessWidget {
  const PremiumScreenHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    super.key,
    this.accent,
    this.leading,
    this.trailing,
    this.compact = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color? accent;
  final Widget? leading;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.headerBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(tokens.cardPadding),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 56 : 76),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              PremiumRoundIconBadge(
                icon: icon,
                accent: effectiveAccent,
                size: compact ? AppIconSizes.badge : tokens.iconBadgeSize,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        height: 1.28,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.md),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
