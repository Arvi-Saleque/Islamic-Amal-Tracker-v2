import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

// ─── Public entry point ───────────────────────────────────────────────────────

/// Dark-green prayer focus card shown on the home dashboard.
class HomePrayerFocusCard extends ConsumerWidget {
  const HomePrayerFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final today = DateTime.now();

    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final timesAsync = ref.watch(prayerTimesProvider(today));

    return prayerAsync.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.prayerAccent),
      error: (e, _) => PremiumErrorCard(message: e.toString()),
      data: (summary) {
        final settings = settingsAsync.asData?.value;
        final isConfigured = settings?.hasLocation ?? false;
        final times = timesAsync.asData?.value;

        _NextPrayer? nextPrayer;
        if (times != null) {
          nextPrayer = _computeNextPrayer(times);
        }

        return _DarkPrayerCard(
          summary: summary,
          isConfigured: isConfigured,
          times: times,
          timesLoading: timesAsync.isLoading,
          nextPrayer: nextPrayer,
        );
      },
    );
  }
}

// ─── Internal data holder ─────────────────────────────────────────────────────

class _NextPrayer {
  const _NextPrayer({required this.name, required this.scheduledTime});

  final String name;
  final DateTime scheduledTime;
}

// ─── Pure functions ───────────────────────────────────────────────────────────

_NextPrayer? _computeNextPrayer(DailyPrayerTimes times) {
  final now = DateTime.now();
  final d = times.date;
  for (final entry in times.entries()) {
    final scheduled = DateTime(
      d.year,
      d.month,
      d.day,
      entry.time.hour,
      entry.time.minute,
    );
    if (scheduled.isAfter(now)) {
      return _NextPrayer(name: entry.name, scheduledTime: scheduled);
    }
  }
  return null;
}

String _countdownLabel(DateTime scheduledTime, AppLocalizations l10n) {
  final remaining = scheduledTime.difference(DateTime.now());
  if (remaining.isNegative || remaining.inSeconds < 60) {
    return l10n.homeCountdownStartingNow;
  }
  final hours = remaining.inHours;
  final minutes = remaining.inMinutes % 60;
  if (hours > 0) return l10n.homeCountdownHoursMinutes(hours, minutes);
  return l10n.homeCountdownMinutes(minutes);
}

String _prayerLabel(String name, AppLocalizations l10n) =>
    switch (name.toLowerCase()) {
      'fajr' => l10n.fajr,
      'dhuhr' => l10n.dhuhr,
      'asr' => l10n.asr,
      'maghrib' => l10n.maghrib,
      'isha' => l10n.isha,
      'jumuah' => l10n.jumuah,
      _ => name,
    };

String _formatTime(BuildContext context, DateTime dt) {
  final tod = TimeOfDay.fromDateTime(dt);
  return MaterialLocalizations.of(context).formatTimeOfDay(tod);
}

// ─── Dark card ────────────────────────────────────────────────────────────────

class _DarkPrayerCard extends StatelessWidget {
  const _DarkPrayerCard({
    required this.summary,
    required this.isConfigured,
    required this.timesLoading,
    this.times,
    this.nextPrayer,
  });

  final HomePrayerSummary summary;
  final bool isConfigured;
  final bool timesLoading;
  final DailyPrayerTimes? times;
  final _NextPrayer? nextPrayer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      decoration: BoxDecoration(
        color: tokens.homePrayerCardBackground,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: tokens.homePrayerCardBackground.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top row: next prayer info + arc ring
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: isConfigured
                    ? _NextPrayerPanel(
                        times: times,
                        timesLoading: timesLoading,
                        nextPrayer: nextPrayer,
                      )
                    : const _SetupPrompt(),
              ),
              const SizedBox(width: AppSpacing.lg),
              _PrayerArcRing(
                completed: summary.completed,
                total: summary.total,
              ),
            ],
          ),

          // Prayer chips row
          if (summary.prayers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _PrayerChipsRow(
              prayers: summary.prayers,
              nextPrayerName: nextPrayer?.name,
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Next prayer panel (left side) ───────────────────────────────────────────

class _NextPrayerPanel extends StatelessWidget {
  const _NextPrayerPanel({
    required this.timesLoading,
    this.times,
    this.nextPrayer,
  });

  final bool timesLoading;
  final DailyPrayerTimes? times;
  final _NextPrayer? nextPrayer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    if (timesLoading && times == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: tokens.homeProgressAccent,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.homeProgressLoading,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.homePrayerCardMuted,
            ),
          ),
        ],
      );
    }

    if (times == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            color: tokens.homePrayerCardMuted,
            size: AppIconSizes.md,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.homeProgressError,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.homePrayerCardMuted,
            ),
          ),
        ],
      );
    }

    if (nextPrayer == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.homeNextPrayer.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: tokens.homePrayerCardMuted,
              letterSpacing: 0.8,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Icon(
            Icons.check_circle_outline_rounded,
            color: tokens.homeProgressAccent,
            size: AppIconSizes.lg,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.homeAllPrayersCompleted,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.homePrayerCardText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    final countdown = _countdownLabel(nextPrayer!.scheduledTime, l10n);
    final timeStr = _formatTime(context, nextPrayer!.scheduledTime);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "NEXT PRAYER" label
        Text(
          l10n.homeNextPrayer.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: tokens.homePrayerCardMuted,
            letterSpacing: 0.8,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),

        // Prayer name
        Text(
          _prayerLabel(nextPrayer!.name, l10n),
          style: textTheme.headlineMedium?.copyWith(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xs),

        // Time row
        Row(
          children: [
            Icon(
              Icons.access_time_rounded,
              color: tokens.homeProgressAccent,
              size: AppIconSizes.sm,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              timeStr,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.homePrayerCardText,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),

        // Countdown row
        Row(
          children: [
            Icon(
              Icons.hourglass_empty_rounded,
              color: tokens.homeProgressAccent,
              size: AppIconSizes.sm,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              countdown,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.homePrayerCardText,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // "View Prayer Times" pill button
        GestureDetector(
          onTap: () => context.go('/prayer'),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: tokens.homeProgressAccent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              '${l10n.homeOpenPrayer} ›',
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textInverse,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Setup prompt (when prayer not configured) ────────────────────────────────

class _SetupPrompt extends StatelessWidget {
  const _SetupPrompt();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.mosque_outlined,
          color: tokens.homePrayerCardMuted,
          size: AppIconSizes.lg,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.homePrayerTimesNotConfiguredTitle,
          style: textTheme.titleSmall?.copyWith(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.homePrayerTimesNotConfiguredSubtitle,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.homePrayerCardMuted,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.md),
        GestureDetector(
          onTap: () => context.go('/prayer'),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: tokens.homeProgressAccent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              l10n.homeSetLocation,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textInverse,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Arc ring (right side) ────────────────────────────────────────────────────

class _PrayerArcRing extends StatelessWidget {
  const _PrayerArcRing({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final progress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "TODAY'S PRAYERS",
          style: textTheme.labelSmall?.copyWith(
            color: tokens.homePrayerCardMuted,
            letterSpacing: 0.6,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: 90,
          height: 90,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: progress),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, animValue, _) {
              return CustomPaint(
                painter: _ArcPainter(
                  progress: animValue,
                  fillColor: tokens.homeProgressAccent,
                  trackColor: tokens.homeProgressAccentTrack,
                  strokeWidth: 10,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        total == 0 ? '0/0' : '$completed/$total',
                        style: textTheme.titleMedium?.copyWith(
                          color: tokens.homePrayerCardText,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        l10n.homeCompletedTargets,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.homePrayerCardMuted,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Prayer chips row ─────────────────────────────────────────────────────────

class _PrayerChipsRow extends StatelessWidget {
  const _PrayerChipsRow({required this.prayers, this.nextPrayerName});

  final List<HomePrayerItem> prayers;
  final String? nextPrayerName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < prayers.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _DarkPrayerChip(
              item: prayers[i],
              isNext:
                  nextPrayerName != null &&
                  prayers[i].name.toLowerCase() ==
                      nextPrayerName!.toLowerCase(),
            ),
          ),
        ],
      ],
    );
  }
}

class _DarkPrayerChip extends StatelessWidget {
  const _DarkPrayerChip({required this.item, required this.isNext});

  final HomePrayerItem item;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final (bg, fg, icon) = _appearance(tokens, item.status, isNext);

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isNext
              ? tokens.homeProgressAccent
              : tokens.homePrayerCardText.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: AppIconSizes.option),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _prayerLabel(item.name, l10n),
            style: textTheme.labelSmall?.copyWith(color: fg, fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  (Color, Color, IconData) _appearance(
    AppThemeTokens tokens,
    String status,
    bool isNext,
  ) {
    final chipBg = tokens.homePrayerCardText.withValues(alpha: 0.08);

    if (isNext) {
      return (
        tokens.homeProgressAccent.withValues(alpha: 0.15),
        tokens.homeProgressAccent,
        Icons.access_time_rounded,
      );
    }

    return switch (status) {
      'prayed' => (chipBg, tokens.successColor, Icons.check_circle_rounded),
      'missed' => (chipBg, tokens.dangerColor, Icons.close_rounded),
      'kaza' => (chipBg, tokens.warningColor, Icons.schedule_rounded),
      'excused' => (chipBg, tokens.homePrayerCardMuted, Icons.remove_rounded),
      _ => (
        chipBg,
        tokens.homePrayerCardMuted,
        Icons.radio_button_unchecked_rounded,
      ),
    };
  }
}

// ─── Arc painter ──────────────────────────────────────────────────────────────

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.progress,
    required this.fillColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color fillColor;
  final Color trackColor;
  final double strokeWidth;

  static const double _sweepDeg = 270.0;
  static const double _startDeg = 135.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final startRad = _toRad(_startDeg);
    final sweepRad = _toRad(_sweepDeg);

    canvas.drawArc(rect, startRad, sweepRad, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      canvas.drawArc(rect, startRad, sweepRad * clamped, false, fillPaint);
    }
  }

  static double _toRad(double degrees) => degrees * math.pi / 180.0;

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}
