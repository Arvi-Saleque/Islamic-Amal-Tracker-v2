import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class DhikrTasbihCounter extends StatefulWidget {
  const DhikrTasbihCounter({
    required this.title,
    required this.subtitle,
    required this.completed,
    required this.target,
    required this.onAdd,
    required this.onMinus,
    required this.onPlusTen,
    required this.onReset,
    super.key,
  });

  final String title;
  final String? subtitle;
  final int completed;
  final int target;
  final VoidCallback onAdd;
  final VoidCallback onMinus;
  final VoidCallback onPlusTen;
  final VoidCallback onReset;

  @override
  State<DhikrTasbihCounter> createState() => _DhikrTasbihCounterState();
}

class _DhikrTasbihCounterState extends State<DhikrTasbihCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTap() {
    _pulseController.forward().then((_) => _pulseController.reverse());
    widget.onAdd();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final isComplete = widget.target > 0 && widget.completed >= widget.target;
    final progress = widget.target == 0
        ? 0.0
        : (widget.completed / widget.target).clamp(0.0, 1.0);
    final primaryColor = isComplete ? tokens.success : tokens.dhikrAccent;

    return Column(
      children: [
        // Title & Subtitle Info Focus
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: tokens.dhikrAccent.withValues(alpha: 0.2), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                style: textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                  fontFamily: 'HindSiliguri',
                ),
                textAlign: TextAlign.center,
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  widget.subtitle!,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'HindSiliguri',
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        
        // Main Circular Tasbih
        GestureDetector(
          onTap: _handleTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: _scaleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                child: child,
              );
            },
            child: SizedBox(
              width: 240,
              height: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer ring
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: progress),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, animValue, _) {
                      return CustomPaint(
                        size: const Size(240, 240),
                        painter: _TasbihRingPainter(
                          progress: animValue,
                          fillColor: primaryColor,
                          trackColor: tokens.cardBackgroundSoft,
                          strokeWidth: 8,
                        ),
                      );
                    },
                  ),
                  // Inner circle
                  Container(
                    width: 192,
                    height: 192,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.cardBackground,
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withValues(alpha: 0.04),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${widget.completed}',
                          style: textTheme.displayLarge?.copyWith(
                            color: primaryColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 76,
                            height: 1.0,
                            letterSpacing: -1.0,
                            fontFamily: 'HindSiliguri',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          widget.target == 0
                              ? l10n.noTarget
                              : l10n.ofTarget(widget.target),
                          style: textTheme.titleSmall?.copyWith(
                            color: tokens.textMuted,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'HindSiliguri',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        
        // Counter Action Buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ActionButton(
              label: '− 1',
              onTap: widget.onMinus,
              color: tokens.textSecondary,
              tokens: tokens,
            ),
            const SizedBox(width: AppSpacing.sm),
            _ActionButton(
              label: '+ 1',
              onTap: widget.onAdd,
              color: tokens.dhikrAccent,
              tokens: tokens,
            ),
            const SizedBox(width: AppSpacing.sm),
            _ActionButton(
              label: '+ 10',
              onTap: widget.onPlusTen,
              color: tokens.dhikrAccent,
              tokens: tokens,
            ),
            const SizedBox(width: AppSpacing.sm),
            _ActionButton(
              icon: Icons.refresh_rounded,
              label: l10n.reset,
              onTap: widget.onReset,
              color: tokens.textSecondary,
              tokens: tokens,
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    required this.tokens,
  });

  final IconData? icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(
          color: color.withValues(alpha: 0.3),
          width: 1.0,
        ),
      ),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 10,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  fontFamily: 'HindSiliguri',
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TasbihRingPainter extends CustomPainter {
  const _TasbihRingPainter({
    required this.progress,
    required this.fillColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color fillColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Start at top (-90 degrees)
    const startRad = -math.pi / 2;
    const sweepRad = 2 * math.pi;

    canvas.drawArc(rect, startRad, sweepRad, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    
    // Draw tiny beads on the track
    final beadRadius = strokeWidth * 0.25;
    final beadPaint = Paint()
      ..color = fillColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    
    for (int i = 0; i < 33; i++) {
      final angle = startRad + (i / 33) * sweepRad;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      canvas.drawCircle(Offset(x, y), beadRadius, beadPaint);
    }

    if (clamped > 0) {
      canvas.drawArc(rect, startRad, sweepRad * clamped, false, fillPaint);
    }
  }

  @override
  bool shouldRepaint(_TasbihRingPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}
