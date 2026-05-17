part of '../../stats_screen.dart';

class StatsCalendarDayCell extends StatelessWidget {
  const StatsCalendarDayCell({
    required this.summary,
    required this.inCurrentMonth,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final CalendarDaySummary summary;
  final bool inCurrentMonth;
  final bool selected;
  final VoidCallback onTap;

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final primaryColor = Theme.of(context).primaryColor;
    final isToday = _isToday(summary.date);

    // Determine colors based on progress intensity
    Color bgColor = tokens.cardBackgroundSoft.withValues(
      alpha: inCurrentMonth ? 0.3 : 0.1,
    );
    Color borderColor = Colors.transparent;
    List<BoxShadow>? shadows;

    if (summary.isPerfectDay) {
      // Perfect day: gold-accent border/glow
      bgColor = tokens.successColor.withValues(alpha: 0.25);
      borderColor = tokens.warningColor;
      shadows = [
        BoxShadow(
          color: tokens.warningColor.withValues(alpha: 0.3),
          blurRadius: 12,
          spreadRadius: 1,
        ),
      ];
    } else if (summary.overallProgress >= 0.5) {
      // Good day: stronger fill
      bgColor = tokens.successColor.withValues(alpha: 0.15);
      borderColor = tokens.successColor.withValues(alpha: 0.3);
    } else if (summary.partialCount > 0 || summary.overallProgress > 0) {
      // Partial day: medium progress fill
      bgColor = tokens.warningColor.withValues(alpha: 0.15);
      borderColor = tokens.warningColor.withValues(alpha: 0.3);
    } else if (summary.hasAnyRecord) {
      // Has record but no positive progress: subtle border or muted mark
      bgColor = tokens.cardBackgroundSoft;
      borderColor = tokens.dividerColor.withValues(alpha: 0.5);
    } else {
      // Empty day: low opacity / surface color
      bgColor = tokens.cardBackgroundSoft.withValues(
        alpha: inCurrentMonth ? 0.3 : 0.1,
      );
      borderColor = Colors.transparent;
    }

    if (selected) {
      borderColor = tokens.textPrimary;
      bgColor = bgColor.withValues(alpha: (bgColor.a + 0.1).clamp(0.0, 1.0));
      shadows = [
        BoxShadow(
          color: tokens.shadowColor.withValues(alpha: 0.08),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ];
    }

    if (isToday && !selected && !summary.isPerfectDay) {
      borderColor = primaryColor.withValues(alpha: 0.8);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: borderColor,
              width: (isToday || selected || summary.isPerfectDay) ? 1.5 : 1.0,
            ),
            boxShadow: shadows,
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      summary.date.day.toString(),
                      style: textTheme.labelLarge?.copyWith(
                        color: inCurrentMonth
                            ? tokens.textPrimary
                            : tokens.textMuted,
                        fontWeight: isToday || selected
                            ? FontWeight.w900
                            : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    // Indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (summary.hasAnyActivity)
                          _buildDot(tokens.successColor),
                        if (summary.hasPrivateReflection)
                          _buildDot(tokens.reportsAccent),
                        if (summary.partialCount > 0)
                          _buildDot(tokens.warningColor),
                      ],
                    ),
                  ],
                ),
              ),
              if (isToday)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDot(Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      width: 4,
      height: 4,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

Color _dayAccent(AppThemeTokens tokens, CalendarDaySummary summary) {
  if (summary.isPerfectDay) return tokens.successColor;
  if (summary.missedCount > 0) return tokens.dangerColor;
  if (summary.partialCount > 0 || summary.hasAnyActivity) {
    return tokens.warningColor;
  }
  if (summary.hasAnyRecord) return tokens.infoColor;
  return tokens.textMuted;
}
