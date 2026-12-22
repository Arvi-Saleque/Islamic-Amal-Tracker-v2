import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A few small bars that move while recitation plays and stand still when
/// it doesn't (or when the widget isn't on screen), so it costs nothing
/// on a paused or hidden player.
class QuranAudioEqualizer extends StatefulWidget {
  const QuranAudioEqualizer({
    required this.color,
    required this.playing,
    this.size = 24,
    super.key,
  });

  final Color color;
  final bool playing;
  final double size;

  @override
  State<QuranAudioEqualizer> createState() => _QuranAudioEqualizerState();
}

class _QuranAudioEqualizerState extends State<QuranAudioEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant QuranAudioEqualizer old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final reduce = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    if (widget.playing && !reduce) {
      if (!_anim.isAnimating) _anim.repeat();
    } else {
      _anim.stop();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _BarsPainter(
          color: widget.color,
          t: _anim,
          moving: widget.playing,
        ),
      ),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.color, required this.t, required this.moving})
    : super(repaint: t);

  final Color color;
  final Animation<double> t;
  final bool moving;

  static const _rest = [0.45, 0.75, 1.0, 0.6];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width / 9;
    final step = size.width / _rest.length;
    for (var i = 0; i < _rest.length; i++) {
      final h = moving
          ? 0.35 +
                0.65 *
                    (0.5 + 0.5 * math.sin((t.value + i * 0.23) * 2 * math.pi))
                        .abs()
          : _rest[i];
      final x = step * (i + 0.5);
      final bar = size.height * h * 0.9;
      canvas.drawLine(
        Offset(x, (size.height + bar) / 2),
        Offset(x, (size.height - bar) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.color != color || old.moving != moving;
}
