import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumCircleStatusBadge extends StatelessWidget {
  const PremiumCircleStatusBadge({
    required this.icon,
    super.key,
    this.accent,
    this.active = true,
    this.size = AppIconSizes.badge,
    this.iconSize,
    this.glow = false,
  });

  final IconData icon;
  final Color? accent;
  final bool active;
  final double size;
  final double? iconSize;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active
            ? effectiveAccent.withValues(alpha: 0.16)
            : tokens.cardBackground,
        border: Border.all(
          color: effectiveAccent.withValues(alpha: active ? 0.64 : 0.42),
          width: glow ? 2 : 1.4,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: effectiveAccent.withValues(alpha: 0.20),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: effectiveAccent, size: iconSize ?? size * 0.55),
    );
  }
}
