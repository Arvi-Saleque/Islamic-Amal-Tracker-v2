import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import 'floating_bottom_nav_item.dart';

const double kIamPillHeight = 72.0;
const double kIamFabSize = 60.0;
const double kIamFabSticksOut = 28.0;
const double kIamNavHorizontalMargin = 0.0;
const double kIamNotchMargin = 6.0;

class FloatingNotchedBottomNav extends StatefulWidget {
  const FloatingNotchedBottomNav({
    required this.items,
    required this.currentIndex,
    super.key,
  });

  final List<FloatingBottomNavItem> items;
  final int currentIndex;

  @override
  State<FloatingNotchedBottomNav> createState() =>
      _FloatingNotchedBottomNavState();
}

class _FloatingNotchedBottomNavState extends State<FloatingNotchedBottomNav> {
  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    // We add bottom padding to the total height so the background color extends to the screen edge
    final extraBottomSpace = bottomPadding > 0 ? bottomPadding : 0.0;
    final totalHeight = kIamPillHeight + kIamFabSticksOut + extraBottomSpace;

    return TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: widget.currentIndex.toDouble(),
          end: widget.currentIndex.toDouble(),
        ),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (context, animatedIndex, child) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final pillWidth = availableWidth - (kIamNavHorizontalMargin * 2);
              final tabWidth = pillWidth / widget.items.length;
              final activeTabCenterX = (animatedIndex + 0.5) * tabWidth;

              return SizedBox(
                height: totalHeight,
                width: availableWidth,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. The Pill Background
                    Positioned(
                      top: kIamFabSticksOut,
                      left: kIamNavHorizontalMargin,
                      right: kIamNavHorizontalMargin,
                      bottom: 0,
                      child: CustomPaint(
                        painter: _NotchedPillPainter(
                          color: tokens.elevatedCardBackground,
                          shadowColor: tokens.shadowColor,
                          notchCenterX: activeTabCenterX,
                          notchRadius: (kIamFabSize / 2) + kIamNotchMargin,
                          fabTopRelative: -kIamFabSticksOut,
                          topCornerRadius: 24.0,
                        ),
                      ),
                    ),

                    // 2. The Inactive Tabs inside the Pill
                    Positioned(
                      top: kIamFabSticksOut,
                      left: kIamNavHorizontalMargin,
                      right: kIamNavHorizontalMargin,
                      bottom: extraBottomSpace,
                      child: Row(
                        children: List.generate(widget.items.length, (index) {
                          final item = widget.items[index];
                          // Opacity approaches 0 as animatedIndex approaches index
                          final distance = (animatedIndex - index).abs();
                          final opacity = distance.clamp(0.0, 1.0);

                          return SizedBox(
                            width: tabWidth,
                            child: Opacity(
                              opacity: opacity,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(24),
                                  onTap: item.onTap,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        item.icon,
                                        color: tokens.unselectedNavColor,
                                        size: 24,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: tokens.unselectedNavColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    // 3. The Floating Active Button
                    Positioned(
                      top: 0,
                      left: kIamNavHorizontalMargin + activeTabCenterX - (kIamFabSize / 2),
                      child: _ActiveFloatingButton(
                        item: widget.items[widget.currentIndex],
                        tokens: tokens,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
  }
}

class _ActiveFloatingButton extends StatelessWidget {
  const _ActiveFloatingButton({required this.item, required this.tokens});

  final FloatingBottomNavItem item;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: kIamFabSize,
            height: kIamFabSize,
            decoration: BoxDecoration(
              color: tokens.selectedNavBackground,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: tokens.selectedNavBackground.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              item.selectedIcon,
              color: tokens.selectedNavColor,
              size: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.label,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotchedPillPainter extends CustomPainter {
  _NotchedPillPainter({
    required this.color,
    required this.shadowColor,
    required this.notchCenterX,
    required this.notchRadius,
    required this.fabTopRelative,
    required this.topCornerRadius,
  });

  final Color color;
  final Color shadowColor;
  final double notchCenterX;
  final double notchRadius;
  final double fabTopRelative;
  final double topCornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final host = Rect.fromLTWH(0, 0, size.width, size.height);
    final guest = Rect.fromLTWH(
      notchCenterX - notchRadius,
      fabTopRelative - kIamNotchMargin, // precise positioning
      notchRadius * 2,
      notchRadius * 2,
    );

    final path = _getOuterPath(host, guest, topCornerRadius);

    // Draw shadow
    canvas.drawShadow(path, shadowColor, 8.0, true);

    // Draw pill
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
    
    // Subtle border for premium feel
    final borderPaint = Paint()
      ..color = shadowColor.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(path, borderPaint);
  }

  Path _getOuterPath(Rect host, Rect guest, double radius) {
    final pillPath = Path()
      ..addRRect(RRect.fromRectAndCorners(
        host,
        topLeft: Radius.circular(radius),
        topRight: Radius.circular(radius),
      ));

    if (!host.overlaps(guest)) {
      return pillPath;
    }

    final double r = guest.width / 2.0;
    const double s1 = 12.0; // Margin added to the curve
    const double s2 = 1.0;

    final double a = -1.0 * r - s2;
    final double b = host.top - guest.center.dy;

    final double n2 = math.sqrt(b * b * r * r * (a * a + b * b - r * r));
    final double p2xA = ((a * r * r) - n2) / (a * a + b * b);
    final double p2xB = ((a * r * r) + n2) / (a * a + b * b);
    final double p2yA = math.sqrt(r * r - p2xA * p2xA);
    final double p2yB = math.sqrt(r * r - p2xB * p2xB);

    final List<Offset> p = List<Offset>.filled(6, Offset.zero);

    p[0] = Offset(a - s1, b);
    p[1] = Offset(a, b);
    final double cmp = b < 0 ? -1.0 : 1.0;
    p[2] = cmp * p2yA > cmp * p2yB ? Offset(p2xA, p2yA) : Offset(p2xB, p2yB);

    p[3] = Offset(-1.0 * p[2].dx, p[2].dy);
    p[4] = Offset(-1.0 * p[1].dx, p[1].dy);
    p[5] = Offset(-1.0 * p[0].dx, p[0].dy);

    for (int i = 0; i < p.length; i += 1) {
      p[i] += guest.center;
    }

    final notchMask = Path()
      ..moveTo(host.left - 1000, host.top)
      ..lineTo(p[0].dx, p[0].dy)
      ..quadraticBezierTo(p[1].dx, p[1].dy, p[2].dx, p[2].dy)
      ..arcToPoint(
        p[3],
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..quadraticBezierTo(p[4].dx, p[4].dy, p[5].dx, p[5].dy)
      ..lineTo(host.right + 1000, host.top)
      ..lineTo(host.right + 1000, host.bottom + 1000)
      ..lineTo(host.left - 1000, host.bottom + 1000)
      ..close();

    return Path.combine(PathOperation.intersect, pillPath, notchMask);
  }

  @override
  bool shouldRepaint(covariant _NotchedPillPainter oldDelegate) {
    return oldDelegate.notchCenterX != notchCenterX ||
        oldDelegate.color != color ||
        oldDelegate.shadowColor != shadowColor;
  }
}
