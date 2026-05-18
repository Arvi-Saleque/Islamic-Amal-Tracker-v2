import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

/// Thin, reusable progress bar for home dashboard cards.
class HomeMiniProgressBar extends StatelessWidget {
  const HomeMiniProgressBar({
    required this.progress,
    required this.accent,
    super.key,
    this.trackColor,
    this.height = 7.0,
  });

  final double progress;
  final Color accent;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = progress.clamp(0.0, 1.0);
    final track = trackColor ?? tokens.progressTrack;

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.pillRadius),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: clamped,
              child: ColoredBox(color: accent),
            ),
          ],
        ),
      ),
    );
  }
}
