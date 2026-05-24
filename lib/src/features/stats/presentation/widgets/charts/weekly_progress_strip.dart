part of '../../stats_screen.dart';

class WeeklyProgressStrip extends StatelessWidget {
  const WeeklyProgressStrip({required this.days, super.key});

  final List<CalendarDaySummary> days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final visibleDays = days.take(DateTime.daysPerWeek).toList();

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.statsThisWeek,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: tokens.reportsAccent,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var i = 0; i < visibleDays.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: _DayStripBar(
                      day: visibleDays[i],
                      dayLetter: _weekdayShort(visibleDays[i].date, l10n),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayStripBar extends StatelessWidget {
  const _DayStripBar({required this.day, required this.dayLetter});

  final CalendarDaySummary day;
  final String dayLetter;

  bool get _isToday {
    final now = DateTime.now();
    return day.date.year == now.year &&
        day.date.month == now.month &&
        day.date.day == now.day;
  }

  bool get _isFuture {
    final today = AppDateUtils.dateOnly(DateTime.now());
    return day.date.isAfter(today);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isToday = _isToday;
    final isFuture = _isFuture;
    final accent = _dayAccent(tokens, day);

    Color dotColor = Colors.transparent;
    if (!isFuture) {
      if (day.isPerfectDay) {
        dotColor = tokens.warningColor;
      } else if (day.hasAnyActivity) {
        dotColor = tokens.successColor;
      } else if (day.hasAnyRecord) {
        dotColor = tokens.textMuted;
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: isToday
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: tokens.reportsAccent.withValues(alpha: 0.35),
              ),
              color: tokens.reportsAccent.withValues(alpha: 0.06),
            )
          : null,
      padding: isToday
          ? const EdgeInsets.symmetric(vertical: AppSpacing.xs)
          : EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            dayLetter,
            style: textTheme.labelSmall?.copyWith(
              color: isToday
                  ? tokens.reportsAccent
                  : (isFuture
                        ? tokens.textMuted.withValues(alpha: 0.5)
                        : tokens.textMuted),
              fontWeight: isToday ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 60,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                FractionallySizedBox(
                  heightFactor: 1,
                  widthFactor: 0.55,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isFuture
                          ? tokens.progressTrack.withValues(alpha: 0.5)
                          : tokens.progressTrack,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                if (!isFuture)
                  FractionallySizedBox(
                    heightFactor: day.overallProgress.clamp(0.06, 1.0),
                    widthFactor: 0.55,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: day.hasAnyRecord ? 0.8 : 0.2,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                if (!isFuture && day.isPerfectDay)
                  Positioned(
                    top: 0,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: tokens.warningColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: tokens.warningColor.withValues(alpha: 0.5),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            day.date.day.toString(),
            style: textTheme.labelSmall?.copyWith(
              color: isToday
                  ? tokens.textPrimary
                  : (isFuture
                        ? tokens.textSecondary.withValues(alpha: 0.4)
                        : tokens.textSecondary),
              fontWeight: isToday ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}
