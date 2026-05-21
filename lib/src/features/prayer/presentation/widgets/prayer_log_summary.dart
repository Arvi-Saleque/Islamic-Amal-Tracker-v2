import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import 'prayer_helpers.dart';

class DashedCirclePainter extends CustomPainter {
  DashedCirclePainter({
    required this.color,
    this.dashWidth = 4,
    this.dashSpace = 3,
    this.strokeWidth = 1.5,
  });

  final Color color;
  final double dashWidth;
  final double dashSpace;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final radius = size.width / 2;
    final circumference = 2 * 3.141592653589793 * radius;
    final dashCount = (circumference / (dashWidth + dashSpace)).floor();

    final adjustedDashWidth = dashWidth;
    final adjustedDashSpace =
        (circumference - (dashCount * adjustedDashWidth)) / dashCount;

    final center = Offset(size.width / 2, size.height / 2);
    double startAngle = 0;

    for (int i = 0; i < dashCount; i++) {
      final startAngleRad = startAngle;
      final sweepAngleRad = adjustedDashWidth / radius;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngleRad,
        sweepAngleRad,
        false,
        paint,
      );

      startAngle += sweepAngleRad + (adjustedDashSpace / radius);
    }
  }

  @override
  bool shouldRepaint(covariant DashedCirclePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashSpace != dashSpace ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class PrayerStatusIndicator extends StatelessWidget {
  const PrayerStatusIndicator({
    required this.status,
    required this.isExpanded,
    super.key,
  });

  final FardStatus status;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goldColor = isDark ? tokens.primaryAccent : const Color(0xFFDCA100);

    const double size = 36.0;

    if (isExpanded) {
      // Expanded: Gold circle with solid gold dot in center
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: goldColor, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: goldColor,
          ),
        ),
      );
    }

    if (status == FardStatus.prayed) {
      // Completed: Beautiful deep green circle with a white checkmark
      final greenColor =
          isDark ? const Color(0xFF5E8B75) : const Color(0xFF486B5A);
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: greenColor,
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 18,
        ),
      );
    }

    // Pending/Not Marked: Custom dashed border circular painter
    final dashedColor = isDark
        ? tokens.textSecondary.withValues(alpha: 0.5)
        : const Color(0xFF486B5A).withValues(alpha: 0.5);
    return CustomPaint(
      size: const Size(size, size),
      painter: DashedCirclePainter(
        color: dashedColor,
        dashWidth: 4.5,
        dashSpace: 3.5,
        strokeWidth: 1.5,
      ),
    );
  }
}

class PrayerLogSummary extends StatelessWidget {
  const PrayerLogSummary({
    required this.log,
    required this.timeOfDay,
    required this.isExpanded,
    required this.status,
    required this.onNotePressed,
    super.key,
  });

  final PrayerLog log;
  final TimeOfDay timeOfDay;
  final bool isExpanded;
  final FardStatus status;
  final VoidCallback onNotePressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final title = log.isJumuah
        ? l10n.jumuah
        : prayerNameLabel(l10n, log.prayerName);

    final subtitle = log.isJumuah
        ? l10n.jumuahMode
        : l10n.fardRakat(log.fardRakat);

    final timeString = AppTimeFormatter.formatTimeOfDay(timeOfDay, l10n.localeName);

    // Style colors matching the mockup
    final goldColor = isDark ? tokens.primaryAccent : const Color(0xFFDCA100);
    final greenColor = isDark ? const Color(0xFF5E8B75) : const Color(0xFF486B5A);

    final timeColor = isExpanded
        ? goldColor
        : (status == FardStatus.prayed ? greenColor : (isDark ? tokens.textSecondary : const Color(0xFF486B5A)));

    final chevronColor = isExpanded
        ? goldColor
        : (isDark ? tokens.textSecondary.withValues(alpha: 0.6) : const Color(0xFF8B8B8B));

    return Row(
      children: [
        PrayerStatusIndicator(
          status: status,
          isExpanded: isExpanded,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  color: isExpanded
                      ? (isDark ? tokens.textPrimary : const Color(0xFF1E3A2F))
                      : tokens.textPrimary,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'serif',
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              timeString,
              style: TextStyle(
                color: timeColor,
                fontWeight: isExpanded ? FontWeight.w900 : FontWeight.w700,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              isExpanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: chevronColor,
              size: 24,
            ),
          ],
        ),
      ],
    );
  }
}
