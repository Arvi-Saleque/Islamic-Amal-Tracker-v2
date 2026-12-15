import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumScreenHeader extends StatelessWidget {
  const PremiumScreenHeader({
    required this.title,
    required this.subtitle,
    this.icon,
    super.key,
    this.accent,
    this.leading,
    this.trailing,
    this.compact = false,
  });

  final String title;
  final String subtitle;
  final IconData? icon;
  final Color? accent;
  final Widget? leading;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    final double headerRadius = 24.0;
    final double iconBoxSize = compact ? 44.0 : 60.0;
    final double iconSize = compact ? 22.0 : 32.0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(headerRadius),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ]),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(headerRadius),
        child: Stack(
          children: [
            // 1. Light cream/gold gradient background lerped with static accent color
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.cardBackground,
                      Color.lerp(tokens.cardBackground, effectiveAccent, 0.06)!,
                    ],
                  ),
                ),
              ),
            ),

            // 2. Subtle Islamic geometric background pattern overlay
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 180,
              child: Opacity(
                opacity: isDark ? 0.08 : 0.15,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    return LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.transparent,
                        effectiveAccent.withValues(alpha: 0.1),
                        effectiveAccent,
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ).createShader(rect);
                  },
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/home/cover.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                ),
              ),
            ),

            // 3. Main Row Content
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: compact ? AppSpacing.md : (AppSpacing.lg + 2),
              ),
              child: Row(
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: AppSpacing.md),
                  ],
                  if (icon != null) ...[
                    // Icon container
                    Container(
                      width: iconBoxSize,
                      height: iconBoxSize,
                      decoration: BoxDecoration(
                        color: effectiveAccent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: effectiveAccent, size: iconSize),
                    ),
                    const SizedBox(width: AppSpacing.md + 2),
                  ],

                  // Text content in the center
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.headlineMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: compact ? 20 : 26,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          subtitle,
                          maxLines: compact ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            fontSize: compact ? 11.5 : 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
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
          ],
        ),
      ),
    );
  }
}
