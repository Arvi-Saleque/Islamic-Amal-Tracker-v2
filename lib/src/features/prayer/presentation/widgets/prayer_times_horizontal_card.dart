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
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';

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
    final locationLabel = switch (settingsAsync) {
      AsyncData(:final value) =>
        value.locationLabel?.isNotEmpty == true
            ? value.locationLabel!
            : l10n.currentLocation,
      _ => l10n.currentLocation,
    };

    // Watch tomorrow's times for resolving today's Isha/Tahajjud
    final tomorrow = date.add(const Duration(days: 1));
    final tomorrowTimesAsync = ref.watch(prayerTimesProvider(tomorrow));
    final tomorrowTimes = tomorrowTimesAsync.value?.times;

    const resolver = PrayerWindowResolver();
    final todayWindows = resolver.resolveWindows(times, tomorrowTimes);

    // Identify active or upcoming hero window
    final PrayerWindow heroWindow;
    final bool isHeroActive;

    if (isToday) {
      final activeWindow = resolver.resolveCurrentWindow(
        times,
        now,
        tomorrowTimes,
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

    final localeCode = Localizations.localeOf(context).languageCode;
    final timeRange = AppTimeFormatter.formatRange(
      heroWindow.startTime,
      heroWindow.endTime,
      localeCode,
    );
    final title = PrayerNameLocalizer.localizeWindowType(
      context,
      heroWindow.type,
    );
    final badgeText = _badgeTextForWindowType(context, heroWindow.type);
    final iconData = _iconForWindowType(heroWindow.type);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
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
                        fontWeight: FontWeight.w900,
                        fontFamily: 'serif',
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
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Settings Clock Icon circular badge
              GestureDetector(
                onTap: () => showPrayerTimeSettings(context),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.cardBackgroundSoft,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: tokens.shadowColor.withValues(
                          alpha: isDark ? 0.15 : 0.04,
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
                    Icons.access_time_outlined,
                    color: tokens.primaryAccent,
                    size: 20,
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
                  boxShadow: [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(
                        alpha: isDark ? 0.1 : 0.03,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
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
                          fontWeight: FontWeight.w900,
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
      case PrayerWindowType.tahajjudBest:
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
      case PrayerWindowType.tahajjudBest:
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
  });

  final String title;
  final String badgeText;
  final bool isToday;
  final bool isActive;
  final String timeRange;
  final IconData iconData;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Active or fallback colors
    final List<Color> gradientColors = isActive
        ? [
            tokens.primaryAccent.withValues(alpha: isDark ? 0.15 : 0.15),
            tokens.primaryAccent.withValues(alpha: isDark ? 0.05 : 0.03),
          ]
        : [tokens.cardBackgroundSoft, tokens.cardBackgroundSoft];

    final borderColor = isActive
        ? tokens.primaryAccent.withValues(alpha: 0.6)
        : tokens.borderColor;

    final shadowColor = isActive
        ? tokens.primaryAccent.withValues(alpha: 0.15)
        : Colors.transparent;

    final textColor = isActive ? tokens.primaryAccent : tokens.textPrimary;

    final iconColor = isActive ? tokens.primaryAccent : tokens.textSecondary;

    final subtitleColor = isActive
        ? tokens.primaryAccent.withValues(alpha: 0.7)
        : tokens.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: isActive ? 1.5 : 1.0),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Elegant star pattern overlay in background
          Positioned(
            right: -10,
            bottom: -25,
            child: Opacity(
              opacity: isActive ? 0.06 : 0.02,
              child: Icon(
                Icons.star_outline_rounded,
                size: 130,
                color: iconColor,
              ),
            ),
          ),

          Row(
            children: [
              // Large elegant icon badge
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: isActive
                      ? tokens.primaryAccent.withValues(alpha: 0.12)
                      : tokens.cardBackground,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive
                        ? tokens.primaryAccent.withValues(alpha: 0.3)
                        : tokens.borderColor,
                    width: 1.0,
                  ),
                ),
                child: Icon(iconData, color: iconColor, size: 30),
              ),
              const SizedBox(width: 16),

              // Prayer details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dual badges (Status + category)
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (isToday)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? tokens.primaryAccent.withValues(alpha: 0.15)
                                  : tokens.cardBackgroundSoft,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isActive
                                    ? tokens.primaryAccent.withValues(
                                        alpha: 0.4,
                                      )
                                    : tokens.borderColor,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              (isActive ? l10n.activeNow : l10n.upcoming)
                                  .toUpperCase(),
                              style: textTheme.labelSmall?.copyWith(
                                color: isActive
                                    ? tokens.primaryAccent
                                    : tokens.textSecondary,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.cardBackgroundSoft,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: tokens.borderColor,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            badgeText.toUpperCase(),
                            style: textTheme.labelSmall?.copyWith(
                              color: tokens.textSecondary,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    Text(
                      title,
                      style: textTheme.headlineMedium?.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'serif',
                        fontSize: 24,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Time range/duration
                    Text(
                      timeRange,
                      style: textTheme.bodySmall?.copyWith(
                        color: subtitleColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
