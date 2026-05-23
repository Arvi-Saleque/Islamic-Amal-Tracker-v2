import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class SettingsHeaderCard extends StatelessWidget {
  const SettingsHeaderCard({
    required this.title,
    required this.subtitle,
    super.key,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return PremiumCard(
      accent: tokens.primaryAccent,
      glow: true,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -16,
            end: -16,
            child: Icon(
              Icons.settings_suggest_rounded,
              color: tokens.primaryAccent.withValues(alpha: 0.08),
              size: AppIconSizes.display,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PremiumRoundIconBadge(
                    icon: Icons.settings_rounded,
                    accent: tokens.primaryAccent,
                    size: 40,
                    iconSize: 20,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.titleLarge?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  height: AppLineHeights.normal,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
