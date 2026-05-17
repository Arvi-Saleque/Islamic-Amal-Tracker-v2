import 'package:flutter/material.dart';
import '../chips/premium_metric_chip.dart';
import '../indicators/premium_progress_bar.dart';
import '../indicators/premium_round_icon_badge.dart';
import 'premium_card.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumProgressCard extends StatelessWidget {
  const PremiumProgressCard({
    required this.title,
    required this.subtitle,
    required this.progress,
    super.key,
    this.icon,
    this.accent,
    this.valueLabel,
    this.heroValue,
    this.heroSuffix,
    this.heroLabel,
    this.backgroundIcon,
    this.metrics = const [],
    this.footer,
  });

  final String title;
  final String subtitle;
  final double progress;
  final IconData? icon;
  final Color? accent;
  final String? valueLabel;
  final String? heroValue;
  final String? heroSuffix;
  final String? heroLabel;
  final IconData? backgroundIcon;
  final List<Widget> metrics;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.progressFill;

    return PremiumCard(
      accent: effectiveAccent,
      child: Stack(
        children: [
          if (backgroundIcon != null)
            PositionedDirectional(
              top: -20,
              end: -10,
              child: Icon(
                backgroundIcon,
                color: effectiveAccent.withValues(alpha: 0.06),
                size: 128,
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (icon != null) ...[
                    PremiumRoundIconBadge(
                      icon: icon!,
                      accent: effectiveAccent,
                      size: AppIconSizes.xl,
                      iconSize: AppIconSizes.md,
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (valueLabel != null) ...[
                    const SizedBox(width: AppSpacing.md),
                    PremiumMetricChip(
                      icon: Icons.insights_rounded,
                      label: valueLabel!,
                      accent: effectiveAccent,
                    ),
                  ],
                ],
              ),
              if (heroValue != null) ...[
                const SizedBox(height: AppSpacing.lg),
                RichText(
                  text: TextSpan(
                    style: textTheme.displaySmall?.copyWith(
                      color: effectiveAccent,
                      fontWeight: FontWeight.w900,
                    ),
                    children: [
                      TextSpan(text: heroValue),
                      if (heroSuffix != null)
                        TextSpan(
                          text: heroSuffix,
                          style: textTheme.headlineMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                ),
                if (heroLabel != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    heroLabel!,
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: AppSpacing.lg),
              PremiumProgressBar(progress: progress, accent: effectiveAccent),
              if (metrics.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: metrics,
                ),
              ],
              if (footer != null) ...[
                const SizedBox(height: AppSpacing.md),
                footer!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}
