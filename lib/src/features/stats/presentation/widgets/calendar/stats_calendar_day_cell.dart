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
    final primaryColor = tokens.reportsAccent;
    final isToday = _isToday(summary.date);
    final localeName = AppLocalizations.of(context).localeName;

    // Determine colors based on progress intensity
    Color bgColor = tokens.cardBackgroundSoft.withValues(
      alpha: inCurrentMonth ? 0.3 : 0.1,
    );
    Color borderColor = Colors.transparent;
    List<BoxShadow>? shadows;

    final progress = summary.overallProgress;
    if (!summary.hasAnyRecord) {
      // Empty day: low opacity / surface color
      bgColor = tokens.cardBackgroundSoft.withValues(
        alpha: inCurrentMonth ? 0.3 : 0.1,
      );
      borderColor = Colors.transparent;
    } else if (progress < 0.34) {
      // Bad day: lightest reportsAccent fill
      bgColor = tokens.reportsAccent.withValues(alpha: 0.08);
      borderColor = tokens.reportsAccent.withValues(alpha: 0.15);
    } else if (progress < 0.60) {
      // Good day: light-medium reportsAccent fill
      bgColor = tokens.reportsAccent.withValues(alpha: 0.22);
      borderColor = tokens.reportsAccent.withValues(alpha: 0.35);
    } else if (progress <= 0.84) {
      // Better day: medium-dark reportsAccent fill
      bgColor = tokens.reportsAccent.withValues(alpha: 0.48);
      borderColor = tokens.reportsAccent.withValues(alpha: 0.65);
    } else {
      // Best day: strong reportsAccent fill, gold border/glow
      bgColor = tokens.reportsAccent.withValues(alpha: 0.8);
      borderColor = tokens.warningColor;
      shadows = [
        BoxShadow(
          color: tokens.warningColor.withValues(alpha: 0.3),
          blurRadius: 12,
          spreadRadius: 1,
        ),
      ];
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
                      localizeStatsDigits(
                        summary.date.day.toString(),
                        localeName,
                      ),
                      style: textTheme.labelLarge?.copyWith(
                        color: inCurrentMonth
                            ? tokens.textPrimary
                            : tokens.textMuted,
                        fontWeight: isToday || selected
                            ? FontWeight.w700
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
  if (!summary.hasAnyRecord) return tokens.textMuted.withValues(alpha: 0.15);

  final progress = summary.overallProgress;
  if (progress < 0.34) {
    return tokens.reportsAccent.withValues(alpha: 0.25); // Bad
  } else if (progress < 0.60) {
    return tokens.reportsAccent.withValues(alpha: 0.48); // Good
  } else if (progress <= 0.84) {
    return tokens.reportsAccent.withValues(alpha: 0.72); // Better
  } else {
    return tokens.reportsAccent; // Best
  }
}
