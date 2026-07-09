import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumTimelineCheck extends StatelessWidget {
  const PremiumTimelineCheck({
    required this.isCompleted,
    required this.onTap,
    super.key,
    this.accent,
    this.size = 30,
  });

  final bool isCompleted;
  final VoidCallback? onTap;
  final Color? accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isCompleted ? effectiveAccent : tokens.cardBackground,
          border: Border.all(
            color: isCompleted ? effectiveAccent : tokens.borderColor,
            width: 2,
          ),
        ),
        child: isCompleted
            ? Icon(
                Icons.check_rounded,
                size: size * 0.6,
                color: colorScheme.onPrimary,
              )
            : null,
      ),
    );
  }
}
