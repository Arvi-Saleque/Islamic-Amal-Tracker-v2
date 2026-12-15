import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/prayer_name_localizer.dart';
import '../../data/prayer_settings_repository.dart';
import '../../data/prayer_time_models.dart';
import '../../data/prayer_time_service.dart';
import '../../domain/prayer_window_resolver.dart';
import '../prayer_times_card.dart';
import '../sheets/all_prayer_times_sheet.dart';
import '../prayer_showcase.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../utils/location_name_localizer.dart';

class PrayerTimesHorizontalCard extends ConsumerWidget {
  const PrayerTimesHorizontalCard({
    required this.date,
    required this.times,
    super.key,
  });

  final DateTime date;
  final DailyPrayerTimes times;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final now = ref.watch(minuteTickerProvider);
    final isToday = AppDateUtils.isSameDate(date, now);

    // Retrieve active location label from prayerTimeSettingsProvider
    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final rawLocationLabel = switch (settingsAsync) {
      AsyncData(:final value) =>
        value.locationLabel?.isNotEmpty == true
            ? value.locationLabel!
            : l10n.currentLocation,
      _ => l10n.currentLocation,
    };
    final localeCode = Localizations.localeOf(context).languageCode;
    final locationLabel = LocationNameLocalizer.localize(
      rawLocationLabel,
      localeCode,
    );

    // Watch tomorrow's times for resolving today's Isha/Tahajjud
    final tomorrow = date.add(const Duration(days: 1));
    final tomorrowTimesAsync = ref.watch(prayerTimesProvider(tomorrow));
    final tomorrowTimes = tomorrowTimesAsync.value?.times;
    final yesterdayTimes = ref
        .watch(
          prayerTimesProvider(DateTime(date.year, date.month, date.day - 1)),
        )
        .value
        ?.times;

    const resolver = PrayerWindowResolver();
    final todayWindows = resolver.resolveWindows(
      times,
      tomorrowTimes,
      yesterdayTimes,
    );

    // Identify active or upcoming hero window
    final PrayerWindow heroWindow;
    final bool isHeroActive;

    if (isToday) {
      final activeWindow = resolver.resolveCurrentWindow(
        times,
        now,
        tomorrowTimes,
        yesterdayTimes,
      );
      if (activeWindow != null) {
        heroWindow = activeWindow;
        isHeroActive = true;
      } else {
        final nextFard = resolver.resolveNextFard(times, now, tomorrowTimes);
        if (nextFard != null) {
          heroWindow = nextFard;
          isHeroActive = false;
        } else {
          if (tomorrowTimes != null) {
            final tomorrowWindows = resolver.resolveWindows(tomorrowTimes);
            heroWindow = tomorrowWindows.firstWhere(
              (w) => w.type == PrayerWindowType.fajr,
            );
            isHeroActive = false;
          } else {
            heroWindow = todayWindows.firstWhere(
              (w) => w.type == PrayerWindowType.fajr,
            );
            isHeroActive = false;
          }
        }
      }
    } else {
      heroWindow = todayWindows.firstWhere(
        (w) => w.type == PrayerWindowType.fajr,
        orElse: () => PrayerWindow(
          type: PrayerWindowType.fajr,
          startTime: DateTime(
            date.year,
            date.month,
            date.day,
            times.fajr.hour,
            times.fajr.minute,
          ),
          endTime: DateTime(
            date.year,
            date.month,
            date.day,
            times.sunrise.hour,
            times.sunrise.minute,
          ),
          isForbidden: false,
          isFard: true,
        ),
      );
      isHeroActive = false;
    }

    final timeRange = AppTimeFormatter.formatRange(
      heroWindow.startTime,
      heroWindow.shownEnd,
      localeCode,
    );
    final title = PrayerNameLocalizer.localizeWindowTypeOn(
      context,
      heroWindow.type,
      jumuah: ref.watch(
        jumuahOnDateProvider(
          DateTime(
            heroWindow.startTime.year,
            heroWindow.startTime.month,
            heroWindow.startTime.day,
          ),
        ),
      ),
    );
    final badgeText = _badgeTextForWindowType(context, heroWindow.type);
    final iconData = _iconForWindowType(heroWindow.type);

    double progress = 0.0;
    if (isToday && isHeroActive) {
      final totalSeconds = heroWindow.endTime
          .difference(heroWindow.startTime)
          .inSeconds;
      if (totalSeconds > 0) {
        final elapsedSeconds = now.difference(heroWindow.startTime).inSeconds;
        progress = (elapsedSeconds / totalSeconds).clamp(0.0, 1.0);
      }
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(24),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ]),
        border: Border.all(
          color: tokens.borderColor.withValues(alpha: isDark ? 1.0 : 0.4),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header of the card (Title, Location, Settings Badge)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.prayerTimes,
                      style: textTheme.headlineMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          color: tokens.primaryAccent,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Settings circular badge
              PrayerShowcase.buildTarget(
                context,
                stepIndex: 5,
                borderRadius: BorderRadius.circular(22),
                child: GestureDetector(
                  onTap: () => showPrayerTimeSettings(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tokens.cardBackgroundSoft,
                      shape: BoxShape.circle,
                      boxShadow: context.lightShadows([
                        BoxShadow(
                          color: tokens.shadowColor.withValues(
                            alpha: isDark ? 0.15 : 0.04,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]),
                      border: Border.all(
                        color: tokens.primaryAccent.withValues(alpha: 0.15),
                        width: 1.0,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.settings_rounded,
                      color: tokens.primaryAccent,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // 1. Hero Card
          _HeroPrayerCard(
            title: title,
            badgeText: badgeText,
            isToday: isToday,
            isActive: isHeroActive,
            timeRange: timeRange,
            iconData: iconData,
            progress: progress,
          ),

          const SizedBox(height: 14),

          // 2. Premium "See all prayer times" button/panel
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => showAllPrayerTimesSheet(context, date, times),
              borderRadius: BorderRadius.circular(16),
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: tokens.cardBackgroundSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: tokens.borderColor.withValues(
                      alpha: isDark ? 1.0 : 0.15,
                    ),
                    width: 1.0,
                  ),
                  boxShadow: context.lightShadows([
                    BoxShadow(
                      color: tokens.shadowColor.withValues(
                        alpha: isDark ? 0.1 : 0.03,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ]),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: tokens.primaryAccent.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.calendar_today_rounded,
                        color: tokens.primaryAccent,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.prayerSeeAllTimes.toUpperCase(),
                        style: textTheme.labelLarge?.copyWith(
                          color: tokens.primaryAccent,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.primaryAccent,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _badgeTextForWindowType(BuildContext context, PrayerWindowType type) {
    final l10n = AppLocalizations.of(context);
    switch (type) {
      case PrayerWindowType.fajr:
      case PrayerWindowType.dhuhr:
      case PrayerWindowType.asr:
      case PrayerWindowType.maghrib:
      case PrayerWindowType.isha:
        return l10n.fardPrayerTime;
      case PrayerWindowType.forbiddenSunrise:
      case PrayerWindowType.forbiddenZawal:
      case PrayerWindowType.forbiddenSunset:
        return l10n.forbiddenTime;
      case PrayerWindowType.ishraq:
      case PrayerWindowType.chasht:
        return l10n.naflPrayerTime;
      case PrayerWindowType.tahajjudNight:
        return l10n.tahajjudTime;
    }
  }

  IconData _iconForWindowType(PrayerWindowType type) {
    switch (type) {
      case PrayerWindowType.fajr:
        return Icons.wb_twilight_outlined;
      case PrayerWindowType.dhuhr:
        return Icons.light_mode_outlined;
      case PrayerWindowType.asr:
        return Icons.wb_sunny_outlined;
      case PrayerWindowType.maghrib:
        return Icons.wb_twilight_rounded;
      case PrayerWindowType.isha:
        return Icons.nights_stay_outlined;
      case PrayerWindowType.forbiddenSunrise:
      case PrayerWindowType.forbiddenZawal:
      case PrayerWindowType.forbiddenSunset:
        return Icons.block_flipped;
      case PrayerWindowType.ishraq:
      case PrayerWindowType.chasht:
        return Icons.wb_sunny_rounded;
      case PrayerWindowType.tahajjudNight:
        return Icons.bedtime_outlined;
    }
  }
}

class _HeroPrayerCard extends StatelessWidget {
  const _HeroPrayerCard({
    required this.title,
    required this.badgeText,
    required this.isToday,
    required this.isActive,
    required this.timeRange,
    required this.iconData,
    required this.progress,
  });

  final String title;
  final String badgeText;
  final bool isToday;
  final bool isActive;
  final String timeRange;
  final IconData iconData;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final List<Color> gradientColors = [
      tokens.homePrayerCardBackground,
      tokens.homePrayerCardBackground.withValues(alpha: 0.92),
    ];

    final borderColor = tokens.primaryAccent.withValues(alpha: 0.22);

    final shadowColor = tokens.shadowColor.withValues(alpha: 0.14);

    final iconColor = tokens.primaryAccent;

    final badgeBgColor = tokens.homePrayerCardMuted.withValues(alpha: 0.15);
    final badgeBorderColor = tokens.homePrayerCardMuted.withValues(alpha: 0.3);
    final badgeTextColor = tokens.homePrayerCardText.withValues(alpha: 0.7);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: shadowColor,
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ]),
      ),
      child: Stack(
        children: [
          // Elegant star pattern overlay in background
          Positioned(
            right: -10,
            bottom: -25,
            child: Opacity(
              opacity: 0.05,
              child: Icon(
                Icons.star_outline_rounded,
                size: 130,
                color: iconColor,
              ),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isToday) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBgColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: badgeBorderColor, width: 1),
                      ),
                      child: Text(
                        (isActive ? l10n.activeNow : l10n.upcoming)
                            .toUpperCase(),
                        style: textTheme.labelSmall?.copyWith(
                          color: badgeTextColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBgColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: badgeBorderColor, width: 1),
                    ),
                    child: Text(
                      badgeText.toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(
                        color: badgeTextColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              _HalfRingProgressIndicator(
                progress: progress,
                prayerName: title,
                timeRange: timeRange,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HalfRingProgressIndicator extends StatelessWidget {
  const _HalfRingProgressIndicator({
    required this.progress,
    required this.prayerName,
    required this.timeRange,
  });

  final double progress;
  final String prayerName;
  final String timeRange;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: progress),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, animatedProgress, child) {
        return Stack(
          alignment: Alignment.bottomCenter,
          children: [
            SizedBox(
              width: 140,
              height: 80,
              child: CustomPaint(
                painter: _HalfRingPainter(
                  progress: animatedProgress,
                  accentColor: tokens.homeProgressAccent,
                  trackColor: tokens.homeProgressAccentTrack,
                ),
              ),
            ),
            Positioned(
              bottom: 4,
              child: SizedBox(
                width: 120,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      prayerName,
                      style: TextStyle(
                        color: tokens.homePrayerCardText,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      timeRange,
                      style: TextStyle(
                        color: tokens.homeProgressAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HalfRingPainter extends CustomPainter {
  const _HalfRingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;

  static const strokeWidth = 5.5;

  @override
  void paint(Canvas canvas, Size size) {
    const bottomSpacing = 4.0;
    final center = Offset(size.width / 2, size.height - bottomSpacing);
    final radius = (size.width - strokeWidth) / 2;

    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    if (progress > 0.0) {
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 2.0
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, math.pi, math.pi * progress, false, glowPaint);

      final progressPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, math.pi, math.pi * progress, false, progressPaint);

      final endAngle = math.pi + (math.pi * progress);
      final dotX = center.dx + radius * math.cos(endAngle);
      final dotY = center.dy + radius * math.sin(endAngle);

      final dotPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.fill;

      final dotShadowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.42)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(dotX, dotY), 5.0, dotShadowPaint);
      canvas.drawCircle(Offset(dotX, dotY), 3.0, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HalfRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor;
  }
}
