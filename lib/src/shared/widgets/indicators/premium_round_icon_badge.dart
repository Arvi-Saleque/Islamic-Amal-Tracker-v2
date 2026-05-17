import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumRoundIconBadge extends StatelessWidget {
  const PremiumRoundIconBadge({
    required this.icon,
    super.key,
    this.accent,
    this.size = AppIconSizes.standard,
    this.iconSize = AppIconSizes.header,
  });

  final IconData icon;
  final Color? accent;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: effectiveAccent.withValues(alpha: 0.10),
        border: Border.all(color: effectiveAccent.withValues(alpha: 0.26)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: effectiveAccent, size: iconSize),
    );
  }
}
