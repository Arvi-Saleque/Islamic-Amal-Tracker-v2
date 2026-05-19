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
            color: tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: tokens.borderColor.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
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
                  // Inner glow circle
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.cardBackground,
                      gradient: RadialGradient(
                        colors: [
                          tokens.cardBackground,
                          primaryColor.withValues(alpha: 0.08),
                        ],
                        stops: const [0.5, 1.0],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withValues(alpha: isComplete ? 0.35 : 0.08),
                          blurRadius: isComplete ? 45 : 30,
                          spreadRadius: isComplete ? 10 : 0,
                        ),
                        BoxShadow(
                          color: tokens.shadowColor.withValues(alpha: 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                        // Soft inner glow edge
                        BoxShadow(
                          color: tokens.cardBackground,
                          blurRadius: 8,
                          spreadRadius: -4,
                        ),
                      ],
                      border: Border.all(
                        color: isComplete 
                            ? primaryColor 
                            : tokens.borderColor.withValues(alpha: 0.15),
                        width: isComplete ? 3 : 1,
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
                            fontSize: 72,
                            height: 1.0,
                            letterSpacing: -2.0,
                            fontFamily: 'HindSiliguri',
                            shadows: [
                              Shadow(
                                color: primaryColor.withValues(alpha: 0.3),
                                blurRadius: 16,
                              ),
                            ],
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
              icon: Icons.remove_rounded,
              label: '-1',
              onTap: widget.onMinus,
              color: tokens.textSecondary,
              tokens: tokens,
            ),
            const SizedBox(width: AppSpacing.sm),
            _ActionButton(
              icon: Icons.add_rounded,
              label: '+1',
              onTap: widget.onAdd,
              color: tokens.dhikrAccent,
              tokens: tokens,
            ),
            const SizedBox(width: AppSpacing.sm),
            _ActionButton(
              icon: Icons.add_rounded,
              label: '+10',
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
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    required this.tokens,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens.cardBackgroundSoft.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(
          color: color.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppIconSizes.sm, color: color),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'HindSiliguri',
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

    final trackOuterPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 2
      ..strokeCap = StrokeCap.round;

    final trackPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = fillColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 6
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    // Start at top (-90 degrees)
    const startRad = -math.pi / 2;
    const sweepRad = 2 * math.pi;

    // Draw the channel effect
    canvas.drawArc(rect, startRad, sweepRad, false, trackOuterPaint);
    canvas.drawArc(rect, startRad, sweepRad, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    
    // Draw tiny beads on the track (underneath the active progress)
    final beadRadius = strokeWidth * 0.3;
    final beadPaint = Paint()
      ..color = fillColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;
    
    for (int i = 0; i < 33; i++) {
      final angle = startRad + (i / 33) * sweepRad;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      canvas.drawCircle(Offset(x, y), beadRadius, beadPaint);
    }

    if (clamped > 0) {
      canvas.drawArc(rect, startRad, sweepRad * clamped, false, glowPaint);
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
