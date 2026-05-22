import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/prayer_location_controller.dart';
import 'prayer_helpers.dart';

class PrayerScreenHeader extends ConsumerWidget {
  const PrayerScreenHeader({required this.selectedDate, super.key});

  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // 1. Light cream/gold gradient background
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.cardBackground,
                      Color.lerp(
                        tokens.cardBackground,
                        tokens.primaryAccent,
                        0.06,
                      )!,
                    ],
                  ),
                ),
              ),
            ),

            // 2. Subtle Islamic geometric background pattern overlay
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 180,
              child: Opacity(
                opacity: isDark ? 0.08 : 0.15,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    return LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.transparent,
                        tokens.primaryAccent.withValues(alpha: 0.1),
                        tokens.primaryAccent,
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ).createShader(rect);
                  },
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/home/cover.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                ),
              ),
            ),

            // 3. Main Row Content
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg + 2,
              ),
              child: Row(
                children: [
                  // Beautiful mosque illustration on the left
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: CustomPaint(
                      painter: _MosquePainter(color: tokens.primaryAccent),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md + 2),

                  // Text content in the center
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.prayer,
                          style: textTheme.headlineMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'serif',
                            fontSize: 26,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          l10n.prayerHeaderSubtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // GPS Refresh circular badge on the right
                  GestureDetector(
                    onTap: () async {
                      if (ref.read(prayerLocationControllerProvider)) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.homePrayerTimesFetchingToday),
                          duration: const Duration(seconds: 2),
                          backgroundColor: tokens.primaryAccent,
                        ),
                      );

                      try {
                        await ref
                            .read(prayerLocationControllerProvider.notifier)
                            .fetchLocation();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                l10n.prayerLocationUpdatedSuccessfully,
                              ),
                              backgroundColor: tokens.successColor,
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(getLocalizedError(context, e)),
                              backgroundColor: tokens.dangerColor,
                            ),
                          );
                        }
                      }
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isDark
                            ? tokens.cardBackgroundSoft
                            : tokens.cardBackground,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: tokens.shadowColor.withValues(
                              alpha: isDark ? 0.15 : 0.06,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                        border: Border.all(
                          color: tokens.primaryAccent.withValues(alpha: 0.15),
                          width: 1.0,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.gps_fixed_rounded,
                        color: tokens.primaryAccent,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MosquePainter extends CustomPainter {
  final Color color;

  _MosquePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    // Draw main steps/base at the bottom
    final baseRect = Rect.fromLTRB(w * 0.10, h * 0.72, w * 0.90, h * 0.78);
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, const Radius.circular(1.5)),
      paint,
    );

    // Center onion dome
    final domePath = Path();
    final centerX = w * 0.5;
    final domeBottomY = h * 0.72;
    final domeWidth = w * 0.38;
    final domeHeight = h * 0.34;
    final domeTopY = domeBottomY - domeHeight;

    domePath.moveTo(centerX - domeWidth * 0.5, domeBottomY);
    domePath.cubicTo(
      centerX - domeWidth * 0.62,
      domeBottomY - domeHeight * 0.4,
      centerX - domeWidth * 0.3,
      domeBottomY - domeHeight * 0.95,
      centerX,
      domeTopY,
    );
    domePath.cubicTo(
      centerX + domeWidth * 0.3,
      domeBottomY - domeHeight * 0.95,
      centerX + domeWidth * 0.62,
      domeBottomY - domeHeight * 0.4,
      centerX + domeWidth * 0.5,
      domeBottomY,
    );
    domePath.close();
    canvas.drawPath(domePath, paint);

    // Crescent moon on top of center dome
    final moonCenterY = domeTopY - h * 0.08;
    final moonR = h * 0.04;
    final moonPath = Path();
    moonPath.moveTo(centerX, moonCenterY - moonR);
    moonPath.quadraticBezierTo(
      centerX - moonR * 1.5,
      moonCenterY,
      centerX,
      moonCenterY + moonR,
    );
    moonPath.quadraticBezierTo(
      centerX - moonR * 0.6,
      moonCenterY,
      centerX,
      moonCenterY - moonR,
    );
    canvas.drawPath(moonPath, paint);

    // Star above crescent
    canvas.drawCircle(Offset(centerX, moonCenterY - moonR * 1.3), 0.8, paint);

    // Draw Minarets (Left and Right)
    void drawMinaret(double x) {
      final minW = w * 0.07;
      final minBot = h * 0.72;
      final minTop = h * 0.3;

      // Shaft
      canvas.drawRect(
        Rect.fromLTRB(x - minW * 0.5, minTop + h * 0.1, x + minW * 0.5, minBot),
        paint,
      );

      // Balcony
      final balY = minTop + h * 0.1;
      canvas.drawRect(
        Rect.fromLTRB(x - minW * 0.8, balY - h * 0.03, x + minW * 0.8, balY),
        paint,
      );

      // Top dome of minaret
      final minDomePath = Path();
      final mdBot = balY - h * 0.03;
      final mdTop = mdBot - h * 0.08;
      minDomePath.moveTo(x - minW * 0.5, mdBot);
      minDomePath.cubicTo(
        x - minW * 0.6,
        mdBot - h * 0.04,
        x - minW * 0.3,
        mdTop,
        x,
        mdTop,
      );
      minDomePath.cubicTo(
        x + minW * 0.3,
        mdTop,
        x + minW * 0.6,
        mdBot - h * 0.04,
        x + minW * 0.5,
        mdBot,
      );
      minDomePath.close();
      canvas.drawPath(minDomePath, paint);

      // Spire
      canvas.drawLine(
        Offset(x, mdTop),
        Offset(x, mdTop - h * 0.05),
        strokePaint,
      );
    }

    drawMinaret(centerX - w * 0.28);
    drawMinaret(centerX + w * 0.28);

    // Open Book (Quran) resting on Rehal stand at the bottom
    final bookCenterY = h * 0.84;
    final bookW = w * 0.32;
    final bookH = h * 0.10;

    // Stand (X structure)
    canvas.drawLine(
      Offset(centerX - bookW * 0.25, bookCenterY + bookH * 0.4),
      Offset(centerX + bookW * 0.25, bookCenterY - bookH * 0.1),
      strokePaint,
    );
    canvas.drawLine(
      Offset(centerX + bookW * 0.25, bookCenterY + bookH * 0.4),
      Offset(centerX - bookW * 0.25, bookCenterY - bookH * 0.1),
      strokePaint,
    );

    // Pages (open book)
    final bookPath = Path();
    bookPath.moveTo(centerX, bookCenterY + bookH * 0.05);
    bookPath.quadraticBezierTo(
      centerX - bookW * 0.22,
      bookCenterY - bookH * 0.25,
      centerX - bookW * 0.45,
      bookCenterY - bookH * 0.05,
    );
    bookPath.lineTo(centerX - bookW * 0.45, bookCenterY + bookH * 0.15);
    bookPath.quadraticBezierTo(
      centerX - bookW * 0.22,
      bookCenterY - bookH * 0.05,
      centerX,
      bookCenterY + bookH * 0.25,
    );
    bookPath.quadraticBezierTo(
      centerX + bookW * 0.22,
      bookCenterY - bookH * 0.05,
      centerX + bookW * 0.45,
      bookCenterY + bookH * 0.15,
    );
    bookPath.lineTo(centerX + bookW * 0.45, bookCenterY - bookH * 0.05);
    bookPath.quadraticBezierTo(
      centerX + bookW * 0.22,
      bookCenterY - bookH * 0.25,
      centerX,
      bookCenterY + bookH * 0.05,
    );
    bookPath.close();
    canvas.drawPath(bookPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
