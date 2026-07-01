part of '../../stats_screen.dart';

class MonthlyActivityCalendar extends StatelessWidget {
  const MonthlyActivityCalendar({
    required this.days,
    this.onSelected,
    super.key,
  });

  final List<CalendarDaySummary> days;
  final ValueChanged<DateTime>? onSelected;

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

  String _getLegendLabel(BuildContext context, String key) {
    final l10n = AppLocalizations.of(context);
    return switch (key) {
      'none' => l10n.statsActivityNone,
      'low' => l10n.statsActivityLow,
      'good' => l10n.statsActivityGood,
      'better' => l10n.statsActivityBetter,
      'best' => l10n.statsActivityBest,
      _ => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final monthDays = days.isEmpty
        ? <CalendarDaySummary>[]
        : days.where((day) => day.date.month == days.first.date.month).toList();

    if (monthDays.isEmpty) return const SizedBox.shrink();

    // Find best day among non-future days
    CalendarDaySummary? bestDay;
    for (final day in monthDays) {
      if (!_isFuture(day.date) && day.hasAnyRecord) {
        if (bestDay == null || day.overallProgress > bestDay.overallProgress) {
          bestDay = day;
        }
      }
    }
    final bestDayDate = (bestDay != null && bestDay.overallProgress > 0)
        ? bestDay.date
        : null;

    final firstDay = monthDays.first.date;
    final firstDayWeekday = firstDay.weekday; // 1 = Mon, ..., 7 = Sun
    final leadingEmptyCells = firstDayWeekday - 1;
    final totalCells = leadingEmptyCells + monthDays.length;
    final rowCount = (totalCells / 7).ceil();
    final totalGridCells = rowCount * 7;

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Title and Legend
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                l10n.statsMonthlyCalendarTitle,
                style: textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  _ActivityLegendDot(
                    color: tokens.textMuted.withValues(alpha: 0.15),
                    label: _getLegendLabel(context, 'none'),
                  ),
                  _ActivityLegendDot(
                    color: tokens.reportsAccent.withValues(alpha: 0.25),
                    label: _getLegendLabel(context, 'low'),
                  ),
                  _ActivityLegendDot(
                    color: tokens.reportsAccent.withValues(alpha: 0.48),
                    label: _getLegendLabel(context, 'good'),
                  ),
                  _ActivityLegendDot(
                    color: tokens.reportsAccent.withValues(alpha: 0.72),
                    label: _getLegendLabel(context, 'better'),
                  ),
                  _ActivityLegendDot(
                    color: tokens.reportsAccent,
                    label: _getLegendLabel(context, 'best'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Weekdays Header Row
          const _CalendarWeekdayHeader(),
          const SizedBox(height: AppSpacing.sm),

          // Grid View
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalGridCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (context, index) {
              if (index < leadingEmptyCells || index >= totalCells) {
                // Placeholder cell
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: tokens.dividerColor.withValues(alpha: 0.05),
                      width: 1.0,
                    ),
                  ),
                );
              }

              final daySummary = monthDays[index - leadingEmptyCells];
              final isToday = _isToday(daySummary.date);
              final isBest =
                  bestDayDate != null &&
                  daySummary.date.year == bestDayDate.year &&
                  daySummary.date.month == bestDayDate.month &&
                  daySummary.date.day == bestDayDate.day;

              final cellBorder = isToday
                  ? Border.all(color: tokens.reportsAccent, width: 1.5)
                  : Border.all(
                      color: tokens.dividerColor.withValues(alpha: 0.08),
                      width: 1.0,
                    );

              final cellBg = isToday
                  ? tokens.reportsAccent.withValues(alpha: 0.08)
                  : Colors.transparent;

              final canSelect =
                  onSelected != null && !_isFuture(daySummary.date);

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: canSelect
                      ? () => onSelected!(daySummary.date)
                      : null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: cellBg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: cellBorder,
                      boxShadow: isToday
                          ? [
                              BoxShadow(
                                color: tokens.reportsAccent.withValues(
                                  alpha: 0.1,
                                ),
                                blurRadius: 4,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AppTimeFormatter.localizeDigits(
                            daySummary.date.day.toString(),
                            l10n.localeName,
                          ),
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (isBest)
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: tokens.reportsAccent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.star_rounded,
                              color: tokens.cardBackground,
                              size: 8,
                            ),
                          )
                        else
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _dayAccent(tokens, daySummary),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CalendarWeekdayHeader extends StatelessWidget {
  const _CalendarWeekdayHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final monday = DateTime(2024, 1, 1);

    return Row(
      children: [
        for (var index = 0; index < DateTime.daysPerWeek; index++)
          Expanded(
            child: Text(
              intl.DateFormat.E(
                l10n.localeName,
              ).format(monday.add(Duration(days: index))),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 10,
              ),
            ),
          ),
      ],
    );
  }
}

class _ActivityLegendDot extends StatelessWidget {
  const _ActivityLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.badge),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: tokens.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class MonthlyProgressTrendCard extends StatelessWidget {
  const MonthlyProgressTrendCard({required this.days, super.key});

  final List<CalendarDaySummary> days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    if (days.isEmpty) return const SizedBox.shrink();

    // Group days by the four weeks
    final week1Days = days
        .where((d) => d.date.day >= 1 && d.date.day <= 7)
        .toList();
    final week2Days = days
        .where((d) => d.date.day >= 8 && d.date.day <= 14)
        .toList();
    final week3Days = days
        .where((d) => d.date.day >= 15 && d.date.day <= 21)
        .toList();
    final week4Days = days.where((d) => d.date.day >= 22).toList();

    double calculateWeekAverage(List<CalendarDaySummary> weekDays) {
      if (weekDays.isEmpty) return 0.0;
      double sum = 0.0;
      for (final d in weekDays) {
        sum += d.overallProgress;
      }
      return sum / weekDays.length;
    }

    final w1Avg = calculateWeekAverage(week1Days);
    final w2Avg = calculateWeekAverage(week2Days);
    final w3Avg = calculateWeekAverage(week3Days);
    final w4Avg = calculateWeekAverage(week4Days);

    final weeklyAverages = [w1Avg, w2Avg, w3Avg, w4Avg];

    final firstDay = days.first.date;
    final monthStr = intl.DateFormat('MMM', l10n.localeName).format(firstDay);
    final lastDayNum = days.last.date.day;

    final weekRanges = [
      AppTimeFormatter.localizeDigits(
        "$monthStr 1 - $monthStr 7",
        l10n.localeName,
      ),
      AppTimeFormatter.localizeDigits(
        "$monthStr 8 - $monthStr 14",
        l10n.localeName,
      ),
      AppTimeFormatter.localizeDigits(
        "$monthStr 15 - $monthStr 21",
        l10n.localeName,
      ),
      AppTimeFormatter.localizeDigits(
        "$monthStr 22 - $monthStr $lastDayNum",
        l10n.localeName,
      ),
    ];

    return PremiumCard(
      accent: tokens.primaryAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.statsMonthlyTrendTitle,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.statsMonthlyTrendSubtitle,
            style: textTheme.labelSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 160,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height =
                    constraints.maxHeight -
                    40; // Leave space for week labels and date ranges
                const double paddingX = 24.0;
                final double chartWidth = width - 2 * paddingX;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Grid and line chart
                    Positioned(
                      top: 10,
                      left: 0,
                      right: 0,
                      height: height,
                      child: CustomPaint(
                        painter: _MonthlyTrendLinePainter(
                          weeklyAverages: weeklyAverages,
                          lineColor: tokens.primaryAccent,
                          gridColor: tokens.dividerColor.withValues(
                            alpha: 0.15,
                          ),
                          paddingX: paddingX,
                        ),
                      ),
                    ),

                    // Labels: Week 1, Week 2... and ranges
                    for (var i = 0; i < 4; i++) ...[
                      (() {
                        final x = paddingX + (i / 3) * chartWidth;
                        final y = 10 + (1.0 - weeklyAverages[i]) * height;

                        return Positioned(
                          left: x - 50,
                          top: 0,
                          bottom: 0,
                          width: 100,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Percent text above node
                              Positioned(
                                left: 25,
                                top: y - 22,
                                width: 50,
                                child: Center(
                                  child: Text(
                                    AppTimeFormatter.localizeDigits(
                                      '${(weeklyAverages[i] * 100).round()}%',
                                      l10n.localeName,
                                    ),
                                    style: textTheme.labelSmall?.copyWith(
                                      color: tokens.textPrimary,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              // Dot on chart
                              Positioned(
                                left: 45,
                                top: y - 5,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: tokens.cardBackground,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: tokens.primaryAccent,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: tokens.primaryAccent.withValues(
                                          alpha: 0.2,
                                        ),
                                        blurRadius: 4,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Week label at the very bottom
                              Positioned(
                                left: 10,
                                bottom: 16,
                                width: 80,
                                child: Center(
                                  child: Text(
                                    AppTimeFormatter.localizeDigits(
                                      l10n.statsWeekNumber((i + 1).toString()),
                                      l10n.localeName,
                                    ),
                                    style: textTheme.labelSmall?.copyWith(
                                      color: tokens.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ),
                              // Date range below week label
                              Positioned(
                                left: 0,
                                bottom: 0,
                                width: 100,
                                child: Center(
                                  child: Text(
                                    weekRanges[i],
                                    style: textTheme.labelSmall?.copyWith(
                                      color: tokens.textMuted,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      })(),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyTrendLinePainter extends CustomPainter {
  _MonthlyTrendLinePainter({
    required this.weeklyAverages,
    required this.lineColor,
    required this.gridColor,
    required this.paddingX,
  });

  final List<double> weeklyAverages;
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

    if (weeklyAverages.isEmpty) return;

    final double chartWidth = size.width - 2 * paddingX;
    final points = <Offset>[];
    for (int i = 0; i < weeklyAverages.length; i++) {
      final x = paddingX + (i / 3) * chartWidth;
      final y = size.height - (weeklyAverages[i] * size.height);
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

    // Build smooth cubic bezier path
    final fillPath = Path();
    fillPath.moveTo(points.first.dx, size.height);
    fillPath.lineTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final pStart = points[i];
      final pEnd = points[i + 1];
      final controlX1 = pStart.dx + (pEnd.dx - pStart.dx) / 2;
      final controlY1 = pStart.dy;
      final controlX2 = pStart.dx + (pEnd.dx - pStart.dx) / 2;
      final controlY2 = pEnd.dy;
      fillPath.cubicTo(
        controlX1,
        controlY1,
        controlX2,
        controlY2,
        pEnd.dx,
        pEnd.dy,
      );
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
    for (int i = 0; i < points.length - 1; i++) {
      final pStart = points[i];
      final pEnd = points[i + 1];
      final controlX1 = pStart.dx + (pEnd.dx - pStart.dx) / 2;
      final controlY1 = pStart.dy;
      final controlX2 = pStart.dx + (pEnd.dx - pStart.dx) / 2;
      final controlY2 = pEnd.dy;
      linePath.cubicTo(
        controlX1,
        controlY1,
        controlX2,
        controlY2,
        pEnd.dx,
        pEnd.dy,
      );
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
  bool shouldRepaint(covariant _MonthlyTrendLinePainter oldDelegate) {
    return oldDelegate.weeklyAverages != weeklyAverages ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.paddingX != paddingX;
  }
}
