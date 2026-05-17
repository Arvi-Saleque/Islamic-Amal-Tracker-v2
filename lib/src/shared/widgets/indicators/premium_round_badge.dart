import 'package:flutter/material.dart';
import 'premium_round_icon_badge.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumRoundBadge extends StatelessWidget {
  const PremiumRoundBadge({
    required this.icon,
    required this.color,
    super.key,
    this.size = AppIconSizes.badge,
    this.iconSize = 24,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return PremiumRoundIconBadge(
      icon: icon,
      accent: color,
      size: size,
      iconSize: iconSize,
    );
  }
}
