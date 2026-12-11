import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../core/utils/app_time_formatter.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../../day_planner/presentation/planner_visuals.dart';
import '../../models/amal_time_group.dart';

// The arc is laid out on a 358 x 172 design box; x scales with the card's
// width, y stays as drawn.
const double _designWidth = 358;
const double _arcHeight = 172;
const Offset _p0 = Offset(30, 120);
const Offset _control = Offset(179, -60);
const Offset _p2 = Offset(330, 120);
const Offset _ishaPoint = Offset(334, 128);
const double _horizonY = 106;
const double _dotSize = 44;
const double _dotColumnWidth = 64;

Offset _onArc(double t) {
  final u = 1 - t;
  return _p0 * (u * u) + _control * (2 * u * t) + _p2 * (t * t);
}

Offset _dotCentre(AmalTimeGroup group) => group == AmalTimeGroup.isha
    ? _ishaPoint
    : _onArc(amalSunPathPosition(group));

/// The head of the Amal, Dhikr and Reading pages: the day as the sun's
/// path, with a dot per prayer whose ring fills as that time's items get
/// done, the sun where it is now, and the switches between the whole list
/// and "any time". Defaults are the Amal page's; the other pages pass
/// their [accent] and words.
class AmalSunPathCard extends StatelessWidget {
  const AmalSunPathCard({
    required this.progress,
    required this.completed,
    required this.total,
    required this.selected,
    required this.isAll,
    required this.currentGroup,
    required this.sunPosition,
    required this.nowMinute,
    required this.onPickGroup,
    required this.onPickAll,
    this.accent,
    this.headline,
    this.allLabel,
    this.dotSemantics,
    this.jumuah = false,
    super.key,
  });

  /// A brother's Friday: the Dhuhr dot says Jumu'ah (2026-12-11).
  final bool jumuah;

  final Map<AmalTimeGroup, AmalGroupProgress> progress;
  final int completed;
  final int total;

  /// The open group in the by-time view (null in the list view).
  final AmalTimeGroup? selected;
  final bool isAll;

  /// The prayer whose time it is (null when the day shown is not today).
  final AmalTimeGroup? currentGroup;

  /// 0..1 along the arc, or null (night, or not today).
  final double? sunPosition;
  final int? nowMinute;
  final ValueChanged<AmalTimeGroup> onPickGroup;
  final VoidCallback onPickAll;

  /// The page's colour (default: amal).
  final Color? accent;

  /// The line on top (default: "x/y আমল হয়েছে").
  final String? headline;

  /// The "whole list" pill (default: "সব আমল").
  final String? allLabel;

  /// A dot's screen-reader label from the prayer and its done/total
  /// (default: the amal wording).
  final String Function(String prayer, String done, String total)? dotSemantics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    final accent = this.accent ?? tokens.amal;
    String n(int value) => AppTimeFormatter.localizeDigits('$value', locale);
    final anytime =
        progress[AmalTimeGroup.anytime] ?? const AmalGroupProgress(0, 0);

    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  headline ?? l10n.amalSunDone(n(completed), n(total)),
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (nowMinute != null)
                Text(
                  l10n.plannerNowAt(plannerClock(nowMinute!, locale)),
                  style: textTheme.labelMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final sx = width / _designWidth;
              Offset scaled(Offset p) => Offset(p.dx * sx, p.dy);
              Widget dot(AmalTimeGroup group, String label) {
                final centre = scaled(_dotCentre(group));
                return Positioned(
                  left: centre.dx - _dotColumnWidth / 2,
                  top: centre.dy - _dotSize / 2,
                  width: _dotColumnWidth,
                  child: _SunPathDot(
                    label: label,
                    progress: progress[group] ?? const AmalGroupProgress(0, 0),
                    selected: !isAll && selected == group,
                    isNow: currentGroup == group,
                    accent: accent,
                    semantics: dotSemantics ?? l10n.amalSunDotSemantics,
                    onTap: () => onPickGroup(group),
                  ),
                );
              }

              return SizedBox(
                height: _arcHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: CustomPaint(
                          painter: _SunPathPainter(
                            scaleX: sx,
                            sunPosition: sunPosition,
                            accent: accent,
                            line: tokens.borderStrongColor,
                            night: tokens.dividerColor,
                          ),
                        ),
                      ),
                    ),
                    dot(AmalTimeGroup.fajr, l10n.fajr),
                    dot(AmalTimeGroup.dhuhr, jumuah ? l10n.jumuah : l10n.dhuhr),
                    dot(AmalTimeGroup.asr, l10n.asr),
                    dot(AmalTimeGroup.maghrib, l10n.maghrib),
                    dot(AmalTimeGroup.isha, l10n.isha),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              PremiumSelectablePill(
                label: allLabel ?? l10n.amalSunAll,
                icon: Icons.format_list_bulleted_rounded,
                selected: isAll,
                accent: accent,
                filledWhenSelected: true,
                onTap: onPickAll,
              ),
              // No "anytime" chip with nothing in it ("০/০"), unless it is
              // the one picked.
              if (anytime.total > 0 ||
                  (!isAll && selected == AmalTimeGroup.anytime))
                PremiumSelectablePill(
                  label:
                      '${l10n.amalSunAnytime} · '
                      '${n(anytime.done)}/${n(anytime.total)}',
                  icon: Icons.all_inclusive_rounded,
                  selected: !isAll && selected == AmalTimeGroup.anytime,
                  accent: accent,
                  filledWhenSelected: true,
                  onTap: () => onPickGroup(AmalTimeGroup.anytime),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SunPathDot extends StatelessWidget {
  const _SunPathDot({
    required this.label,
    required this.progress,
    required this.selected,
    required this.isNow,
    required this.accent,
    required this.semantics,
    required this.onTap,
  });

  final String label;
  final AmalGroupProgress progress;
  final bool selected;
  final bool isNow;
  final Color accent;
  final String Function(String prayer, String done, String total) semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    String n(int value) => AppTimeFormatter.localizeDigits('$value', locale);
    final count = '${n(progress.done)}/${n(progress.total)}';

    return Semantics(
      button: true,
      selected: selected,
      label: semantics(label, n(progress.done), n(progress.total)),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: _dotSize,
            height: _dotSize,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: CustomPaint(
                  painter: _RingPainter(
                    fraction: progress.fraction,
                    track: tokens.progressTrack,
                    fill: accent,
                    inner: selected
                        ? accent.withValues(alpha: 0.18)
                        : tokens.cardBackgroundSoft,
                    outline: selected ? tokens.textPrimary : null,
                  ),
                  child: Center(
                    child: Text(
                      count,
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: tokens.cardBackground,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: selected || isNow
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.fraction,
    required this.track,
    required this.fill,
    required this.inner,
    this.outline,
  });

  final double fraction;
  final Color track;
  final Color fill;
  final Color inner;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - stroke / 2;
    if (outline != null) {
      canvas.drawCircle(
        centre,
        radius + stroke / 2 + 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = outline!,
      );
    }
    canvas.drawCircle(centre, radius - stroke / 2, Paint()..color = inner);
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: radius),
        -math.pi / 2,
        2 * math.pi * fraction.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction ||
      old.track != track ||
      old.fill != fill ||
      old.inner != inner ||
      old.outline != outline;
}

class _SunPathPainter extends CustomPainter {
  const _SunPathPainter({
    required this.scaleX,
    required this.sunPosition,
    required this.accent,
    required this.line,
    required this.night,
  });

  final double scaleX;
  final double? sunPosition;
  final Color accent;
  final Color line;
  final Color night;

  Offset _s(Offset p) => Offset(p.dx * scaleX, p.dy);

  @override
  void paint(Canvas canvas, Size size) {
    // Night below the horizon.
    canvas.drawRRect(
      RRect.fromLTRBR(
        0,
        _horizonY,
        size.width,
        size.height,
        const Radius.circular(14),
      ),
      Paint()..color = night.withValues(alpha: 0.45),
    );
    _dashedLine(
      canvas,
      const Offset(0, _horizonY),
      Offset(size.width, _horizonY),
      Paint()
        ..color = line
        ..strokeWidth = 1,
    );

    // The whole day, dashed.
    final whole = Path()
      ..moveTo(_s(_p0).dx, _s(_p0).dy)
      ..quadraticBezierTo(
        _s(_control).dx,
        _s(_control).dy,
        _s(_p2).dx,
        _s(_p2).dy,
      );
    _dashedPath(
      canvas,
      whole,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final t = sunPosition;
    if (t == null) return;
    // The part of the day already passed, solid, then the sun.
    final control = _p0 + (_control - _p0) * t;
    final sun = _onArc(t);
    final passed = Path()
      ..moveTo(_s(_p0).dx, _s(_p0).dy)
      ..quadraticBezierTo(
        _s(control).dx,
        _s(control).dy,
        _s(sun).dx,
        _s(sun).dy,
      );
    canvas.drawPath(
      passed,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      _s(sun),
      13,
      Paint()..color = accent.withValues(alpha: 0.22),
    );
    canvas.drawCircle(_s(sun), 7, Paint()..color = accent);
  }

  void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 3.0, gap = 4.0;
    final length = (b - a).distance;
    final step = (b - a) / length;
    for (var d = 0.0; d < length; d += dash + gap) {
      final end = math.min(d + dash, length);
      canvas.drawLine(a + step * d, a + step * end, paint);
    }
  }

  void _dashedPath(Canvas canvas, Path path, Paint paint) {
    const dash = 4.0, gap = 5.0;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + dash, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SunPathPainter old) =>
      old.scaleX != scaleX ||
      old.sunPosition != sunPosition ||
      old.accent != accent ||
      old.line != line ||
      old.night != night;
}
