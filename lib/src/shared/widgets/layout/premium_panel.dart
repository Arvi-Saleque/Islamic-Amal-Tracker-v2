import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumPanel extends StatelessWidget {
  const PremiumPanel({
    required this.child,
    super.key,
    this.padding,
    this.background,
    this.accent,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? background;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final borderColor = accent == null
        ? tokens.borderColor
        : Color.alphaBlend(accent!.withValues(alpha: 0.22), tokens.borderColor);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background ?? tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(color: borderColor),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ]),
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(tokens.cardPadding),
        child: child,
      ),
    );
  }
}
