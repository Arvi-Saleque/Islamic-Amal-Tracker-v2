import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

/// Thin, reusable progress bar for home dashboard cards.
/// Animates smoothly from 0 to [progress] on first render and between values.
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
    final track = trackColor ?? tokens.cardBackgroundSoft;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: clamped),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: LinearProgressIndicator(
            value: value,
            backgroundColor: track,
            valueColor: AlwaysStoppedAnimation<Color>(accent),
            minHeight: height,
          ),
        );
      },
    );
  }
}
