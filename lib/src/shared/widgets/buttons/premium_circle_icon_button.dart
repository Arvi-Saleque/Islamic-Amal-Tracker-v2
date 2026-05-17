import 'package:flutter/material.dart';
import 'premium_square_icon_button.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumCircleIconButton extends StatelessWidget {
  const PremiumCircleIconButton({
    required this.icon,
    required this.onPressed,
    super.key,
    this.tooltip,
    this.color,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return PremiumSquareIconButton(
      icon: icon,
      tooltip: tooltip ?? '',
      onPressed: onPressed,
      accent: color,
      size: AppIconSizes.badge,
    );
  }
}
