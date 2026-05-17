import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumSquareIconButton extends StatelessWidget {
  const PremiumSquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
    this.accent,
    this.color,
    this.size = AppIconSizes.badge,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? accent;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? color ?? tokens.textSecondary;
    final radius = BorderRadius.circular(AppRadius.md);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: tokens.cardBackgroundSoft,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: tokens.borderColor),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: effectiveAccent, size: AppIconSizes.md),
          ),
        ),
      ),
    );
  }
}
