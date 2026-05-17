import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumProgressBar extends StatelessWidget {
  const PremiumProgressBar({
    required this.progress,
    super.key,
    this.accent,
    this.color,
    this.height = 10,
    this.withStarMarker = false,
  });

  final double progress;
  final Color? accent;
  final Color? color;
  final double height;
  final bool withStarMarker;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = progress.clamp(0.0, 1.0);
    final fill = accent ?? color ?? tokens.progressFill;

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.pillRadius),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: tokens.progressTrack),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: clamped,
              child: ColoredBox(color: fill),
            ),
          ],
        ),
      ),
    );
  }
}
