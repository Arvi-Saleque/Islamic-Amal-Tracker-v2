import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class OnboardingChoiceCard extends StatelessWidget {
  const OnboardingChoiceCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    required this.accent,
    super.key,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(tokens.cardRadius);
    final backgroundColor = selected
        ? Color.alphaBlend(
            accent.withValues(alpha: 0.10),
            tokens.cardBackgroundSoft,
          )
        : tokens.cardBackground;
    final borderColor = selected
        ? accent
        : Color.alphaBlend(accent.withValues(alpha: 0.18), tokens.borderColor);

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: radius,
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          ),
          child: Padding(
            padding: EdgeInsets.all(tokens.cardPadding),
            child: Row(
              children: [
                PremiumRoundIconBadge(icon: icon, accent: accent),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        description,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          height: AppLineHeights.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 160),
                  child: Container(
                    width: AppIconSizes.standard,
                    height: AppIconSizes.standard,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.14),
                      border: Border.all(color: accent.withValues(alpha: 0.38)),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.check_rounded,
                      color: accent,
                      size: AppIconSizes.option,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
