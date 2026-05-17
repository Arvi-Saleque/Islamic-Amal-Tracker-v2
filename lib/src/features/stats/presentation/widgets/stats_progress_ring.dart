part of '../stats_screen.dart';

class StatsProgressRing extends StatelessWidget {
  const StatsProgressRing({
    required this.progress,
    required this.accent,
    required this.label,
    required this.caption,
    super.key,
    this.size = 108,
  });

  final double progress;
  final Color accent;
  final String label;
  final String caption;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: size,
            child: CircularProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              color: accent,
              backgroundColor: tokens.progressTrack,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: textTheme.titleLarge?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                caption,
                style: textTheme.labelMedium?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
