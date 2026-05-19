import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumNoorCard extends StatelessWidget {
  const PremiumNoorCard({
    required this.child,
    super.key,
    this.accent,
    this.backgroundIcon,
    this.padding,
    this.margin,
    this.minHeight,
    this.onTap,
    this.borderRadius,
    this.showGlow = true,
    this.showBackgroundIcon = true,
    this.showAccentRail = false,
    this.compact = false,
  });

  final Widget child;
  final Color? accent;
  final IconData? backgroundIcon;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? minHeight;
  final VoidCallback? onTap;
  final double? borderRadius;
  final bool showGlow;
  final bool showBackgroundIcon;
  final bool showAccentRail;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardAccent = accent ?? tokens.settingsAccent;
    final radius =
        borderRadius ?? (compact ? tokens.cardRadius : tokens.panelRadius);

    Widget content = Padding(
      padding:
          padding ?? EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.xl),
      child: child,
    );

    if (minHeight != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight!),
        child: content,
      );
    }

    final cardContent = Stack(
      children: [
        if (showBackgroundIcon && backgroundIcon != null)
          Positioned(
            right: compact ? -12 : -20,
            bottom: compact ? -12 : -16,
            child: IgnorePointer(
              ignoring: true,
              child: Icon(
                backgroundIcon,
                size: compact ? 64 : 110,
                color: cardAccent.withValues(alpha: isDark ? 0.05 : 0.03),
              ),
            ),
          ),
        if (showAccentRail)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: true,
              child: Container(
                width: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [cardAccent, cardAccent.withValues(alpha: 0.35)],
                  ),
                ),
              ),
            ),
          ),
        content,
      ],
    );

    Widget card = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cardAccent.withValues(alpha: isDark ? 0.12 : 0.06),
            tokens.elevatedCardBackground,
            tokens.cardBackgroundSoft,
          ],
          stops: const [0, 0.4, 1],
        ),
        border: Border.all(
          color: cardAccent.withValues(alpha: isDark ? 0.25 : 0.15),
          width: 1,
        ),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: cardAccent.withValues(alpha: 0.08),
                  blurRadius: compact ? 12 : 24,
                  offset: Offset(0, compact ? 4 : 8),
                ),
                BoxShadow(
                  color: tokens.shadowColor.withValues(alpha: 0.04),
                  blurRadius: compact ? 8 : 16,
                  offset: Offset(0, compact ? 2 : 4),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                splashColor: cardAccent.withValues(alpha: 0.1),
                highlightColor: cardAccent.withValues(alpha: 0.05),
                child: cardContent,
              )
            : cardContent,
      ),
    );

    return card;
  }
}
