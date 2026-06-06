import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_preview.dart';
import '../../../core/theme/app_theme_preset.dart';
import '../../../core/theme/app_theme_tokens.dart';

class AppThemeChoiceCard extends StatelessWidget {
  const AppThemeChoiceCard({
    required this.preset,
    required this.title,
    required this.selected,
    required this.onTap,
    super.key,
    this.description,
  });

  final AppThemePreset preset;
  final String title;
  final String? description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final previewColors = preset.previewColors;
    final accent = previewColors[1];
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
                _ThemePreviewSurface(colors: previewColors),
                const SizedBox(width: AppSpacing.md),
                Container(
                  width: AppSpacing.xs,
                  height: AppIconSizes.badge,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(AppRadius.badge),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (description != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            height: AppLineHeights.compact,
                          ),
                        ),
                      ],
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

class _ThemePreviewSurface extends StatelessWidget {
  const _ThemePreviewSurface({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      width: AppIconSizes.listLabel,
      height: AppIconSizes.badge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final color in colors) Expanded(child: ColoredBox(color: color)),
        ],
      ),
    );
  }
}
