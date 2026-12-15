import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../utils/dhikr_tap_target.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../core/utils/app_number_formatter.dart';

import '../utils/dhikr_l10n_helper.dart';
import '../../widgets/arabic_name.dart';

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
    this.captureRestore,
    this.onCustomAmount,
    this.isMissionMode = false,
    this.targetLabel,
    this.lockNote,
    this.onMarkDone,
    this.noCap = false,
    super.key,
  });

  /// Counting goes on past [target] ([dhikrHasNoCap]: the amal challenge's
  /// Istighfar and Durood); the target only marks the day done.
  final bool noCap;

  final String title;
  final String? subtitle;
  final int completed;
  final int target;
  // May return a Future: when it fails the shown count goes back to the
  // saved one and a message says it was not saved.
  final FutureOr<void> Function() onAdd;
  final VoidCallback onMinus;
  final VoidCallback onPlusTen;
  final FutureOr<void> Function() onReset;

  /// Called at "রিসেট", before it is saved: returns what puts the counts
  /// back as they were (the snackbar's "ফিরিয়ে নিন", 2026-11-17). It is
  /// taken at the reset, so it still works after the counter shows another
  /// dhikr or is gone (routine review #4). Without it no undo is offered.
  final FutureOr<void> Function() Function()? captureRestore;
  final FutureOr<void> Function(int amount)? onCustomAmount;
  final bool isMissionMode;

  /// Shown under the count instead of "of {target}", e.g. "of 33 this time"
  /// when the counter counts one routine time and the cards show the day.
  final String? targetLabel;

  /// Set when the counter may not count now (its routine time has not come,
  /// or is over; the user's rule, 2026-12-07): taps, the amount field and
  /// reset do nothing and this says why under the circle.
  final String? lockNote;

  /// "✓ করেছিলাম" under [lockNote]: marks a time that is over done at once.
  final Future<void> Function()? onMarkDone;

  @override
  State<DhikrTasbihCounter> createState() => _DhikrTasbihCounterState();
}

class _DhikrTasbihCounterState extends State<DhikrTasbihCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  late TextEditingController _inputController;
  int? _localCompleted;
  bool _marking = false;
  int _saving = 0;
  Timer? _settle;

  /// The shown count becomes the saved one once the saves have had time to
  /// arrive (a save that added less than shown left the higher number on
  /// screen; Play review, 2026-12-07).
  void _settleLater() {
    if (!mounted) return;
    _settle?.cancel();
    _settle = Timer(dhikrCountSettleDelay, () {
      if (!mounted || _saving > 0) return;
      if (_localCompleted != widget.completed) {
        setState(() => _localCompleted = widget.completed);
      }
    });
  }

  bool get _locked => widget.lockNote != null;

  int get _completed => _localCompleted ?? widget.completed;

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
    _inputController = TextEditingController();
    _localCompleted = widget.completed;
  }

  @override
  void didUpdateWidget(DhikrTasbihCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.completed != widget.completed) {
      _localCompleted = widget.completed;
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    _pulseController.dispose();
    _inputController.dispose();
    super.dispose();
  }

  void _submitCustomAmount() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    final normalized = AppNumberFormatter.normalizeDigits(text);
    final amount = int.tryParse(normalized);
    if (amount == null || amount < 0) return;

    final current = _completed;
    final target = widget.noCap ? 0 : widget.target;

    int nextCount = current + amount;
    if (target > 0) {
      nextCount = nextCount.clamp(0, target);
    } else {
      nextCount = math.max(0, nextCount);
    }

    final delta = nextCount - current;
    if (delta != 0) {
      setState(() {
        _localCompleted = nextCount;
      });
      final onCustomAmount = widget.onCustomAmount;
      if (onCustomAmount != null) {
        _save(() => onCustomAmount(delta));
      }
    }

    _inputController.clear();
    FocusScope.of(context).unfocus();
  }

  Future<void> _markDone() async {
    final onMarkDone = widget.onMarkDone;
    if (onMarkDone == null || _marking) return;
    setState(() => _marking = true);
    await _save(onMarkDone);
    if (mounted) setState(() => _marking = false);
  }

  void _handleTap() {
    if (_locked) return;
    if (!widget.noCap && widget.target > 0 && _completed >= widget.target) {
      return;
    }
    setState(() {
      _localCompleted = _completed + 1;
    });
    _pulseController.forward().then((_) => _pulseController.reverse());
    _save(widget.onAdd);
  }

  /// Count to 0, with a few seconds to take it back (a mistaken tap lost
  /// the whole count before).
  void _reset() {
    if (_locked) return;
    final before = _completed;
    if (before == 0) return;
    final restore = widget.captureRestore?.call();
    setState(() => _localCompleted = 0);
    _save(widget.onReset);
    if (restore == null) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.maybeOf(context)
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          key: const ValueKey('dhikr-reset-snackbar'),
          content: Text(l10n.dhikrResetDone),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: l10n.dhikrResetUndo,
            onPressed: () {
              if (mounted) setState(() => _localCompleted = before);
              _save(restore);
            },
          ),
        ),
      );
  }

  Future<void> _save(FutureOr<void> Function() action) async {
    _saving++;
    try {
      await action();
      _settleLater();
    } on DhikrCountNotAdded catch (reason) {
      // Nothing added on purpose (the time is full, or has not started).
      if (!mounted) return;
      setState(() => _localCompleted = widget.completed);
      ScaffoldMessenger.maybeOf(context)
        ?..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(reason.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() => _localCompleted = widget.completed);
      ScaffoldMessenger.maybeOf(context)
        ?..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).dhikrCountSaveFailed),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      _saving--;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final isComplete = widget.target > 0 && _completed >= widget.target;
    final progress = widget.target == 0
        ? 0.0
        : (_completed / widget.target).clamp(0.0, 1.0);
    final primaryColor = isComplete ? tokens.success : tokens.dhikrAccent;

    final localizedTitle = DhikrL10nHelper.localizeItemTitle(
      context,
      widget.title,
    );
    final localizedSubtitle = widget.subtitle != null
        ? DhikrL10nHelper.localizeCategoryName(context, widget.subtitle!)
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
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
            border: Border.all(
              color: tokens.dhikrAccent.withValues(alpha: 0.2),
              width: 1.0,
            ),
            boxShadow: context.lightShadows([
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ArabicAwareName(
                localizedTitle,
                accent: tokens.dhikrAccent,
                style: textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
              ),
              if (localizedSubtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  localizedSubtitle,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth;
                final diameter = math
                    .min(240.0, maxWidth * 0.7)
                    .clamp(160.0, 240.0);
                final innerDiameter = diameter * (192.0 / 240.0); // 0.8 scaling

                final digits = _completed.toString().length;
                double countFontSize = diameter * (76.0 / 240.0); // 76 for 240
                if (digits > 4) {
                  countFontSize = diameter * 0.20; // Scale down for 5+ digits
                } else if (digits > 3) {
                  countFontSize = diameter * 0.25; // Scale down for 4 digits
                }

                return SizedBox(
                  width: diameter,
                  height: diameter,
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
                            size: Size(diameter, diameter),
                            painter: _TasbihRingPainter(
                              progress: animValue,
                              fillColor: primaryColor,
                              trackColor: tokens.cardBackgroundSoft,
                              strokeWidth:
                                  diameter * (8.0 / 240.0), // 8 for 240
                            ),
                          );
                        },
                      ),
                      // Inner circle
                      Container(
                        width: innerDiameter,
                        height: innerDiameter,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.cardBackground,
                          boxShadow: context.lightShadows([
                            BoxShadow(
                              color: primaryColor.withValues(alpha: 0.04),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ]),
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
                              AppTimeFormatter.localizeDigits(
                                '$_completed',
                                l10n.localeName,
                              ),
                              style: textTheme.displayLarge?.copyWith(
                                color: primaryColor,
                                fontWeight: FontWeight.w700,
                                fontSize: countFontSize,
                                height: 1.0,
                                letterSpacing: -1.0,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              widget.target == 0
                                  ? l10n.noTarget
                                  : widget.targetLabel ??
                                        AppTimeFormatter.localizeDigits(
                                          l10n.ofTarget(widget.target),
                                          l10n.localeName,
                                        ),
                              style: textTheme.titleSmall?.copyWith(
                                color: tokens.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        if (widget.lockNote != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: tokens.textSecondary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    widget.lockNote!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (widget.onMarkDone != null) ...[
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: _marking ? null : _markDone,
            icon: const Icon(Icons.check_rounded),
            style: FilledButton.styleFrom(
              backgroundColor: tokens.dhikrAccent,
              minimumSize: const Size(200, 46),
            ),
            label: Text(
              l10n.dhikrMarkDone,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Text(
              l10n.dhikrMarkDoneHint,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(color: tokens.textMuted),
            ),
          ),
        ],
        if (!widget.isMissionMode) ...[
          const SizedBox(height: AppSpacing.xxl),

          // Custom Input Field & Reset Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: TextField(
                      controller: _inputController,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: false,
                        decimal: false,
                      ),
                      enabled: (widget.noCap || !isComplete) && !_locked,
                      style: textTheme.bodyMedium?.copyWith(
                        color: isComplete
                            ? tokens.textMuted
                            : tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.dhikrManualInputHint,
                        hintStyle: textTheme.bodyMedium?.copyWith(
                          color: tokens.textMuted,
                          fontSize: 13,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        filled: true,
                        fillColor: isComplete
                            ? tokens.cardBackgroundSoft
                            : tokens.cardBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: tokens.borderColor,
                            width: 1,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: tokens.dhikrAccent.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: tokens.dhikrAccent,
                            width: 1.5,
                          ),
                        ),
                        suffixIcon: isComplete && !widget.noCap
                            ? null
                            : IconButton(
                                icon: Icon(
                                  Icons.check_circle_rounded,
                                  color: tokens.dhikrAccent,
                                  size: 20,
                                ),
                                onPressed: _submitCustomAmount,
                              ),
                      ),
                      onSubmitted: (_) => _submitCustomAmount(),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                _ActionButton(
                  icon: Icons.refresh_rounded,
                  label: l10n.reset,
                  onTap: _locked ? null : _reset,
                  color: tokens.textSecondary,
                  tokens: tokens,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    this.icon,
    required this.label,
    this.onTap,
    required this.color,
    required this.tokens,
  });

  final IconData? icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(color: color.withValues(alpha: 0.3), width: 1.0),
      ),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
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
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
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
