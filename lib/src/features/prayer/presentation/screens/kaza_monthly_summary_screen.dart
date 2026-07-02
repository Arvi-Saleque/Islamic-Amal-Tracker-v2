import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/kaza_repository.dart';
import '../kaza_showcase.dart';

class KazaMonthlySummaryScreen extends ConsumerStatefulWidget {
  const KazaMonthlySummaryScreen({required this.initialDate, super.key});

  final DateTime initialDate;

  @override
  ConsumerState<KazaMonthlySummaryScreen> createState() =>
      _KazaMonthlySummaryScreenState();
}

class _KazaMonthlySummaryScreenState
    extends ConsumerState<KazaMonthlySummaryScreen> {
  late DateTime _selectedDate;
  bool _isMonthlyShowcaseStartScheduled = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
  }

  void _handleShowcaseStart() {
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = KazaShowcase.configMonthly(context);

    if (pendingReplay == ShowcaseTourId.kazaMonthlySummary) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  void _checkAndStartShowcase() {
    if (_isMonthlyShowcaseStartScheduled) return;

    final dashboardAsync = ref.read(kazaDashboardProvider(_selectedDate));
    final logsAsync = ref.read(kazaLogsForMonthProvider(_selectedDate));

    if (dashboardAsync is! AsyncData ||
        dashboardAsync.isLoading ||
        logsAsync is! AsyncData ||
        logsAsync.isLoading) {
      return;
    }

    _isMonthlyShowcaseStartScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handleShowcaseStart();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    // Watch providers for the selected month
    final dashboardAsync = ref.watch(kazaDashboardProvider(_selectedDate));
    final kazaLogsAsync = ref.watch(kazaLogsForMonthProvider(_selectedDate));

    ref.listen(
      kazaDashboardProvider(_selectedDate),
      (_, _) => _checkAndStartShowcase(),
    );

    ref.listen(
      kazaLogsForMonthProvider(_selectedDate),
      (_, _) => _checkAndStartShowcase(),
    );

    // Also handles providers whose data was already cached.
    _checkAndStartShowcase();

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.kazaMonthlySummaryTitle,
          subtitle: l10n.kazaMonthlySummarySubtitle,
          accent: tokens.prayerAccent,
          leading: PremiumSquareIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
            color: tokens.prayerAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        dashboardAsync.when(
          data: (dashboardData) {
            return kazaLogsAsync.when(
              data: (kazaLogs) {
                return _buildContent(context, dashboardData, kazaLogs);
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) =>
                  Center(child: Text(l10n.commonSomethingWentWrong)),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Center(child: Text(l10n.commonSomethingWentWrong)),
        ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context,
    KazaDashboardData dashboardData,
    List<KazaLog> kazaLogs,
  ) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final monthlyLogs = dashboardData.monthlyLogs;

    // Calculate aggregated stats
    int missedThisMonth = 0; // fardStatus == missed || fardStatus == kaza
    int madeUpFromThisMonth = 0; // fardStatus == kaza
    int pendingFromThisMonth = 0; // fardStatus == missed
    int olderBacklogReduced = 0;

    for (final log in monthlyLogs) {
      if (log.fardStatus == FardStatus.missed.value) {
        missedThisMonth++;
        pendingFromThisMonth++;
      } else if (log.fardStatus == FardStatus.kaza.value) {
        missedThisMonth++;
        madeUpFromThisMonth++;
      }
    }

    for (final log in kazaLogs) {
      olderBacklogReduced += log.count;
    }

    final totalMadeUpThisMonth = madeUpFromThisMonth + olderBacklogReduced;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              0,
            ),
            child: Text(
              l10n.kazaMonthlySummaryDesc,
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 4 Stats Grid
          KazaShowcase.buildTarget(
            context,
            stepIndex: 1,
            tourId: ShowcaseTourId.kazaMonthlySummary,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.event_busy,
                          iconColor: tokens.dangerColor,
                          title: l10n.kazaMissedThisMonth,
                          count: missedThisMonth,
                          subtitle: l10n.kazaNewKazaInMonth(
                            DateFormat.MMMM(
                              l10n.localeName,
                            ).format(_selectedDate),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.check_circle_outline,
                          iconColor: tokens.success,
                          title: l10n.kazaMadeUpThisMonth,
                          count: totalMadeUpThisMonth,
                          subtitle: l10n.kazaCompletedInMonth(
                            DateFormat.MMMM(
                              l10n.localeName,
                            ).format(_selectedDate),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.history,
                          iconColor: tokens.warningColor,
                          title: l10n.kazaPendingFromMonth(
                            DateFormat.MMMM(
                              l10n.localeName,
                            ).format(_selectedDate),
                          ),
                          count: pendingFromThisMonth,
                          subtitle: l10n.kazaFromThisMonth,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.layers_outlined,
                          iconColor: tokens.prayerAccent,
                          title: l10n.kazaOlderBacklogReduced,
                          count: olderBacklogReduced,
                          subtitle: l10n.kazaCompletedFromOlder,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Progress Banner
          KazaShowcase.buildTarget(
            context,
            stepIndex: 2,
            tourId: ShowcaseTourId.kazaMonthlySummary,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: _buildProgressBanner(
                context,
                totalMadeUpThisMonth,
                missedThisMonth,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Breakdown
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              l10n.kazaPrayerBreakdown,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          KazaShowcase.buildTarget(
            context,
            stepIndex: 3,
            tourId: ShowcaseTourId.kazaMonthlySummary,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: _buildPrayerBreakdown(context, monthlyLogs, kazaLogs),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Monthly Chart
          KazaShowcase.buildTarget(
            context,
            stepIndex: 4,
            tourId: ShowcaseTourId.kazaMonthlySummary,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: _buildInsights(
                context,
                totalMadeUpThisMonth,
                madeUpFromThisMonth,
                olderBacklogReduced,
                pendingFromThisMonth,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildProgressBanner(BuildContext context, int madeUp, int missed) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    String title;
    String subtitle;
    IconData icon;
    Color color;

    if (madeUp == 0 && missed == 0) {
      title = l10n.kazaNoDataTitle;
      subtitle = l10n.kazaNoDataSubtitle;
      icon = Icons.insights;
      color = tokens.textSecondary;
    } else if (madeUp >= missed && madeUp > 0) {
      title = l10n.kazaGreatProgressTitle;
      subtitle = l10n.kazaGreatProgressSubtitle(
        AppTimeFormatter.localizeDigits(madeUp.toString(), l10n.localeName),
      );
      icon = Icons.track_changes;
      color = tokens.success;
    } else {
      title = l10n.kazaNeedsAttentionTitle;
      subtitle = l10n.kazaNeedsAttentionSubtitle(
        AppTimeFormatter.localizeDigits(missed.toString(), l10n.localeName),
        AppTimeFormatter.localizeDigits(madeUp.toString(), l10n.localeName),
      );
      icon = Icons.trending_down;
      color = tokens.dangerColor;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: tokens.cardBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrayerBreakdown(
    BuildContext context,
    List<PrayerLog> monthlyLogs,
    List<KazaLog> kazaLogs,
  ) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.prayer,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    l10n.kazaBreakdownMissed,
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.dangerColor,
                      fontSize: 10,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    l10n.kazaBreakdownMadeUp,
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.success,
                      fontSize: 10,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    l10n.kazaBreakdownPending,
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.warningColor,
                      fontSize: 10,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    l10n.kazaBreakdownOlder,
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.prayerAccent,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Rows
          ...[
            PrayerName.fajr,
            PrayerName.dhuhr,
            PrayerName.asr,
            PrayerName.maghrib,
            PrayerName.isha,
          ].map((prayer) {
            int missed = 0;
            int madeUp = 0;
            int pending = 0;
            int older = 0;

            for (final log in monthlyLogs.where(
              (l) => l.prayerName == prayer.value,
            )) {
              if (log.fardStatus == FardStatus.missed.value) {
                missed++;
                pending++;
              } else if (log.fardStatus == FardStatus.kaza.value) {
                missed++;
                madeUp++;
              }
            }

            for (final log in kazaLogs.where(
              (l) => l.prayerName == prayer.value,
            )) {
              older += log.count;
            }

            return _PrayerBreakdownRow(
              prayer: prayer,
              missed: missed,
              madeUpFromMonth: madeUp,
              pending: pending,
              older: older,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInsights(
    BuildContext context,
    int totalMadeUp,
    int madeUpFromMonth,
    int olderBacklog,
    int pendingFromMonth,
  ) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.borderColor),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tokens.prayerAccent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.star, color: tokens.prayerAccent, size: 20),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                l10n.kazaInsightsTitle,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: tokens.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InsightBullet(
                      l10n.kazaInsightsCompleted(
                        AppTimeFormatter.localizeDigits(
                          totalMadeUp.toString(),
                          l10n.localeName,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _InsightBullet(
                      l10n.kazaInsightsOlderBacklog(
                        AppTimeFormatter.localizeDigits(
                          olderBacklog.toString(),
                          l10n.localeName,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _InsightBullet(
                      l10n.kazaInsightsPending(
                        AppTimeFormatter.localizeDigits(
                          pendingFromMonth.toString(),
                          l10n.localeName,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 100,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(100, 100),
                        painter: _DonutChartPainter(
                          value1: totalMadeUp > 0
                              ? madeUpFromMonth / totalMadeUp
                              : 0,
                          value2: totalMadeUp > 0
                              ? olderBacklog / totalMadeUp
                              : 0,
                          color1: tokens.success,
                          color2: tokens.prayerAccent,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppTimeFormatter.localizeDigits(
                              totalMadeUp.toString(),
                              l10n.localeName,
                            ),
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            l10n.kazaChartMadeUp,
                            textAlign: TextAlign.center,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 8,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ChartLegend(
                color: tokens.success,
                label: l10n.kazaChartFromThisMonth,
              ),
              const SizedBox(width: AppSpacing.lg),
              _ChartLegend(
                color: tokens.prayerAccent,
                label: l10n.kazaChartFromOlder,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.count,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final int count;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 16),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.labelSmall?.copyWith(
                    color: iconColor,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppTimeFormatter.localizeDigits(count.toString(), l10n.localeName),
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
              height: 1.1,
            ),
          ),
          Text(
            l10n.kazaPrayersCount,
            style: textTheme.labelSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _PrayerBreakdownRow extends StatelessWidget {
  const _PrayerBreakdownRow({
    required this.prayer,
    required this.missed,
    required this.madeUpFromMonth,
    required this.pending,
    required this.older,
  });

  final PrayerName prayer;
  final int missed;
  final int madeUpFromMonth;
  final int pending;
  final int older;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Icon(
                  _getPrayerIcon(prayer),
                  color: tokens.textSecondary,
                  size: 16,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  _localizePrayerName(context, prayer),
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _BarText(count: missed, color: tokens.dangerColor),
          ),
          Expanded(
            child: _BarText(
              count: madeUpFromMonth + older,
              color: tokens.success,
            ),
          ),
          Expanded(
            child: _BarText(count: pending, color: tokens.warningColor),
          ),
          Expanded(
            child: _BarText(count: older, color: tokens.prayerAccent),
          ),
        ],
      ),
    );
  }

  IconData _getPrayerIcon(PrayerName prayer) {
    switch (prayer) {
      case PrayerName.fajr:
        return Icons.brightness_4_outlined;
      case PrayerName.dhuhr:
        return Icons.light_mode_outlined;
      case PrayerName.asr:
        return Icons.wb_sunny_outlined;
      case PrayerName.maghrib:
        return Icons.nights_stay_outlined;
      case PrayerName.isha:
        return Icons.bedtime_outlined;
    }
  }

  String _localizePrayerName(BuildContext context, PrayerName prayer) {
    final l10n = AppLocalizations.of(context);
    switch (prayer) {
      case PrayerName.fajr:
        return l10n.fajr;
      case PrayerName.dhuhr:
        return l10n.dhuhr;
      case PrayerName.asr:
        return l10n.asr;
      case PrayerName.maghrib:
        return l10n.maghrib;
      case PrayerName.isha:
        return l10n.isha;
    }
  }
}

class _BarText extends StatelessWidget {
  const _BarText({required this.count, required this.color});
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Text(
          AppTimeFormatter.localizeDigits(count.toString(), l10n.localeName),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: count > 0 ? color : tokens.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          height: 3,
          width: 30,
          decoration: BoxDecoration(
            color: count > 0
                ? color.withValues(alpha: 0.5)
                : tokens.borderColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

class _InsightBullet extends StatelessWidget {
  const _InsightBullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: tokens.textSecondary,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: tokens.textSecondary),
        ),
      ],
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  _DonutChartPainter({
    required this.value1,
    required this.value2,
    required this.color1,
    required this.color2,
  });

  final double value1; // 0.0 to 1.0
  final double value2; // 0.0 to 1.0
  final Color color1;
  final Color color2;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final strokeWidth = 14.0;

    final paintBg = Paint()
      ..color = Colors.grey.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius - strokeWidth / 2, paintBg);

    if (value1 == 0 && value2 == 0) return;

    final paint1 = Paint()
      ..color = color1
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    final paint2 = Paint()
      ..color = color2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    final startAngle = -pi / 2;
    final sweep1 = value1 * 2 * pi;
    final sweep2 = value2 * 2 * pi;

    final rect = Rect.fromCircle(
      center: center,
      radius: radius - strokeWidth / 2,
    );
    final gap = (value1 > 0 && value2 > 0) ? 0.1 : 0.0;

    if (value1 > 0) {
      final actualSweep1 = (sweep1 - gap)
          .clamp(0.001, double.infinity)
          .toDouble();
      canvas.drawArc(rect, startAngle, actualSweep1, false, paint1);
    }

    if (value2 > 0) {
      final actualSweep2 = (sweep2 - gap)
          .clamp(0.001, double.infinity)
          .toDouble();
      canvas.drawArc(rect, startAngle + sweep1, actualSweep2, false, paint2);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
