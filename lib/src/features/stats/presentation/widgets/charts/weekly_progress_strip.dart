part of '../../stats_screen.dart';

class WeeklyProgressTrendCard extends StatelessWidget {
  const WeeklyProgressTrendCard({required this.days, super.key});

  final List<CalendarDaySummary> days;

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isFuture(DateTime date) {
    final today = AppDateUtils.dateOnly(DateTime.now());
    return date.isAfter(today);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final visibleDays = days.take(DateTime.daysPerWeek).toList();
    if (visibleDays.isEmpty) return const SizedBox.shrink();

    // Find best day among non-future days
    CalendarDaySummary? bestDay;
    for (final day in visibleDays) {
      if (!_isFuture(day.date) && day.hasAnyRecord) {
        if (bestDay == null || day.overallProgress > bestDay.overallProgress) {
          bestDay = day;
        }
      }
    }
    final bestDayDate = (bestDay != null && bestDay.overallProgress > 0)
        ? bestDay.date
        : null;

    final progressValues = visibleDays
        .map((d) => _isFuture(d.date) ? 0.0 : d.overallProgress)
        .toList();
    final futureFlags = visibleDays.map((d) => _isFuture(d.date)).toList();

    return PremiumCard(
      accent: tokens.primaryAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: Icons.trending_up_rounded,
                accent: tokens.primaryAccent,
                size: AppIconSizes.summary,
                iconSize: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.statsWeeklyProgressTrend,
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.statsWeeklyProgressTrendSubtitle,
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Y-Axis Labels
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final val in ['100%', '75%', '50%', '25%', '0%'])
                        Text(
                          AppTimeFormatter.localizeDigits(val, l10n.localeName),
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textMuted,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                // Chart area
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final height =
                          constraints.maxHeight -
                          25; // Leave space for weekday labels
                      const double paddingX = 16.0;
                      final double chartWidth = width - 2 * paddingX;

                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Custom Paint Background grid & line
                          Positioned(
                            top: 10,
                            left: 0,
                            right: 0,
                            height: height,
                            child: CustomPaint(
                              painter: _LineChartPainter(
                                progressValues: progressValues,
                                futureFlags: futureFlags,
                                lineColor: tokens.primaryAccent,
                                gridColor: tokens.dividerColor.withValues(
                                  alpha: 0.15,
                                ),
                                paddingX: paddingX,
                              ),
                            ),
                          ),
                          // Weekday labels under the chart, positioned exactly at data nodes
                          for (var i = 0; i < visibleDays.length; i++)
                            Positioned(
                              left: (paddingX + (i / 6) * chartWidth) - 20,
                              bottom: 0,
                              child: SizedBox(
                                width: 40,
                                child: Center(
                                  child: Text(
                                    _weekdayShort(visibleDays[i].date, l10n),
                                    style: textTheme.labelSmall?.copyWith(
                                      color: _isToday(visibleDays[i].date)
                                          ? tokens.textPrimary
                                          : tokens.textMuted,
                                      fontWeight: _isToday(visibleDays[i].date)
                                          ? FontWeight.w700
                                          : FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          // Positioned Dots, percentages, and Today/Best badges
                          for (var i = 0; i < visibleDays.length; i++) ...[
                            () {
                              final x = paddingX + (i / 6) * chartWidth;
                              final y = 10 + (1.0 - progressValues[i]) * height;
                              final isToday = _isToday(visibleDays[i].date);
                              final isBest =
                                  bestDayDate != null &&
                                  visibleDays[i].date.year ==
                                      bestDayDate.year &&
                                  visibleDays[i].date.month ==
                                      bestDayDate.month &&
                                  visibleDays[i].date.day == bestDayDate.day;
                              final isFuture = futureFlags[i];

                              return Positioned(
                                left: x - 30,
                                top: y - 36,
                                child: SizedBox(
                                  width: 60,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Best/Today label
                                      SizedBox(
                                        height: 16,
                                        child: isBest
                                            ? Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.star_rounded,
                                                    color: tokens.warningColor,
                                                    size: 9,
                                                  ),
                                                  const SizedBox(width: 1),
                                                  Text(
                                                    l10n.statsLabelBest, // "Best"
                                                    style: textTheme.labelSmall
                                                        ?.copyWith(
                                                          color: tokens
                                                              .warningColor,
                                                          fontSize: 7,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                ],
                                              )
                                            : (isToday
                                                  ? Text(
                                                      l10n.statsPeriodToday, // "Today"
                                                      style: textTheme
                                                          .labelSmall
                                                          ?.copyWith(
                                                            color: tokens
                                                                .primaryAccent,
                                                            fontSize: 7,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                    )
                                                  : const SizedBox.shrink()),
                                      ),
                                      const SizedBox(height: 1),
                                      // Percentage text
                                      Text(
                                        isFuture
                                            ? ''
                                            : AppTimeFormatter.localizeDigits(
                                                '${(progressValues[i] * 100).round()}%',
                                                l10n.localeName,
                                              ),
                                        style: textTheme.labelSmall?.copyWith(
                                          color: isToday
                                              ? tokens.textPrimary
                                              : tokens.textSecondary,
                                          fontSize: 8,
                                          fontWeight: isToday
                                              ? FontWeight.w700
                                              : FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      // Dot itself
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: tokens.cardBackground,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isFuture
                                                ? tokens.progressTrack
                                                : (isToday
                                                      ? tokens.primaryAccent
                                                      : tokens.primaryAccent
                                                            .withValues(
                                                              alpha: 0.7,
                                                            )),
                                            width: isToday ? 2.5 : 2.0,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }(),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.progressValues,
    required this.futureFlags,
    required this.lineColor,
    required this.gridColor,
    required this.paddingX,
  });

  final List<double> progressValues;
  final List<bool> futureFlags;
  final Color lineColor;
  final Color gridColor;
  final double paddingX;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Draw horizontal dashed grid lines
    final double stepY = size.height / 4;
    for (int i = 0; i <= 4; i++) {
      final y = i * stepY;
      _drawDashedLine(canvas, Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (progressValues.isEmpty) return;

    final double chartWidth = size.width - 2 * paddingX;
    final points = <Offset>[];
    for (int i = 0; i < progressValues.length; i++) {
      final x = paddingX + (i / 6) * chartWidth;
      final y = size.height - (progressValues[i] * size.height);
      points.add(Offset(x, y));
    }

    // Paint for filled area (gradient)
    final fillPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        Offset(0, size.height),
        [lineColor.withValues(alpha: 0.18), lineColor.withValues(alpha: 0.0)],
      )
      ..style = PaintingStyle.fill;

    final fillPath = Path();
    fillPath.moveTo(points.first.dx, size.height);
    for (int i = 0; i < points.length; i++) {
      fillPath.lineTo(points[i].dx, points[i].dy);
    }
    fillPath.lineTo(points.last.dx, size.height);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);

    // Paint for line
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final linePath = Path();
    linePath.moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(linePath, linePaint);
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dashWidth = 4.0;
    const double dashSpace = 4.0;
    double startX = p1.dx;
    while (startX < p2.dx) {
      canvas.drawLine(
        Offset(startX, p1.dy),
        Offset(math.min(startX + dashWidth, p2.dx), p1.dy),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.progressValues != progressValues ||
        oldDelegate.futureFlags != futureFlags ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.paddingX != paddingX;
  }
}

class WeeklyCategoryConsistencyCard extends StatelessWidget {
  const WeeklyCategoryConsistencyCard({required this.days, super.key});

  final List<CalendarDaySummary> days;

  bool _isFuture(DateTime date) {
    final today = AppDateUtils.dateOnly(DateTime.now());
    return date.isAfter(today);
  }

  double _getCategoryProgress(CalendarDaySummary day, StatsSectionType type) {
    return switch (type) {
      StatsSectionType.prayer =>
        day.prayerTargetCount > 0
            ? (day.prayerCompletedCount / day.prayerTargetCount)
            : 0.0,
      StatsSectionType.dailyAmal =>
        day.amalTargetCount > 0
            ? (day.amalCompletedCount / day.amalTargetCount)
            : 0.0,
      StatsSectionType.dhikr =>
        day.dhikrTargetTotal > 0
            ? (day.dhikrCompletedTotal / day.dhikrTargetTotal)
            : 0.0,
      StatsSectionType.reading =>
        day.readingTargetTotal > 0
            ? (day.readingCompletedTotal / day.readingTargetTotal)
            : 0.0,
      StatsSectionType.reflection =>
        day.reflectionTotalCount > 0
            ? (day.reflectionPositiveCount / day.reflectionTotalCount)
            : 0.0,
      _ => 0.0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final visibleDays = days.take(DateTime.daysPerWeek).toList();
    if (visibleDays.isEmpty) return const SizedBox.shrink();

    final categories = [
      StatsSectionType.prayer,
      StatsSectionType.dailyAmal,
      StatsSectionType.dhikr,
      StatsSectionType.reading,
      StatsSectionType.reflection,
    ];

    return PremiumCard(
      accent: tokens.primaryAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: Icons.grid_on_rounded,
                accent: tokens.primaryAccent,
                size: AppIconSizes.summary,
                iconSize: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.statsWeeklyConsistencyCategory,
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.statsWeeklyConsistencyCategorySubtitle,
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          // Heatmap grid layout
          Table(
            columnWidths: const {
              0: IntrinsicColumnWidth(),
              1: FlexColumnWidth(),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              // Header row
              TableRow(
                children: [
                  const SizedBox(), // Spacer for category label column
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final day in visibleDays)
                          Expanded(
                            child: Center(
                              child: Text(
                                _weekdayShort(day.date, l10n),
                                style: textTheme.labelSmall?.copyWith(
                                  color: tokens.textMuted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              // Category rows
              for (final cat in categories)
                TableRow(
                  children: [
                    // Left column: Category badge / label
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Container(
                        margin: const EdgeInsets.only(right: AppSpacing.sm),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: cat.accent(tokens).withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: cat.accent(tokens).withValues(alpha: 0.12),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(cat.icon, size: 11, color: cat.accent(tokens)),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              cat.label(l10n),
                              style: textTheme.labelSmall?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Right column: 7 heatmap squares
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final day in visibleDays)
                            () {
                              final progress = _getCategoryProgress(day, cat);
                              final isFuture = _isFuture(day.date);
                              final hasRecord = day.hasAnyRecord;

                              Color cellColor;
                              Border? border;

                              if (isFuture) {
                                cellColor = tokens.cardBackgroundSoft
                                    .withValues(alpha: 0.1);
                                border = Border.all(
                                  color: tokens.progressTrack.withValues(
                                    alpha: 0.2,
                                  ),
                                );
                              } else if (!hasRecord) {
                                cellColor = tokens.cardBackgroundSoft
                                    .withValues(alpha: 0.3);
                              } else {
                                final accent = cat.accent(tokens);
                                if (progress < 0.34) {
                                  cellColor = accent.withValues(alpha: 0.15);
                                } else if (progress < 0.60) {
                                  cellColor = accent.withValues(alpha: 0.40);
                                } else if (progress <= 0.84) {
                                  cellColor = accent.withValues(alpha: 0.65);
                                } else {
                                  cellColor = accent;
                                }
                              }

                              return Expanded(
                                child: AspectRatio(
                                  aspectRatio: 1.0,
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 4.0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cellColor,
                                      borderRadius: BorderRadius.circular(6),
                                      border: border,
                                    ),
                                  ),
                                ),
                              );
                            }(),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Legend row
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                l10n.statsNone, // "Low" or "None"
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textMuted,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              for (final alpha in [0.15, 0.40, 0.65, 1.0])
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 2.0),
                  decoration: BoxDecoration(
                    color: tokens.primaryAccent.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                l10n.statsLegendBest, // "High" or "Best"
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textMuted,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
