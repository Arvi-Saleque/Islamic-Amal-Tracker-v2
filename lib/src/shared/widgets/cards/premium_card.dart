import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumCard extends StatelessWidget {
  const PremiumCard({
    required this.child,
    super.key,
    this.padding,
    this.accent,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.borderWidth = 1,
    this.glow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? accent;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final double borderWidth;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final borderColor = selected
        ? tokens.borderStrongColor
        : accent == null
        ? tokens.borderColor
        : Color.alphaBlend(accent!.withValues(alpha: 0.18), tokens.borderColor);
    final fill = selected ? tokens.cardBackgroundSoft : tokens.cardBackground;
    final radius = BorderRadius.circular(tokens.cardRadius);

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: tokens.shadowColor.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(tokens.cardPadding),
        child: child,
      ),
    );

    if (onTap == null && onLongPress == null) return card;

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        onLongPress: onLongPress,
        child: card,
      ),
    );
  }
}
