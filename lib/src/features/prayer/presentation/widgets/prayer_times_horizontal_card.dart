import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../home/presentation/models/home_dashboard_data.dart';
import '../../../home/presentation/providers/home_dashboard_provider.dart';
import '../../data/prayer_settings_repository.dart';
import '../../data/prayer_time_models.dart';
import '../../domain/prayer_window_resolver.dart';
import '../prayer_times_card.dart';
import 'prayer_helpers.dart';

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

    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    // Retrieve active location label from prayerTimeSettingsProvider
    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final locationLabel = switch (settingsAsync) {
      AsyncData(:final value) => value.locationLabel?.isNotEmpty == true
          ? value.locationLabel!
          : l10n.prayerTimesUnavailable,
      _ => l10n.prayerTimesUnavailable,
    };

    // Determine current active fard prayer window if date is today
    final heroState = ref.watch(homePrayerHeroProvider);
    final activeWindow = isToday ? heroState.currentWindowType : null;

    final entries = times.entries();

    // Determine the Hero entry
    final heroEntry = entries.firstWhere(
      (e) => _isHero(e.name, isToday, activeWindow, heroState),
      orElse: () => entries.first,
    );

    final otherEntries = entries.where((e) => e != heroEntry).toList();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? tokens.cardBackground : const Color(0xFFFCFAF5),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: isDark ? tokens.borderColor : const Color(0xFFF3EAD1).withValues(alpha: 0.4),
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
                          color: isDark ? tokens.primaryAccent : const Color(0xFFC59B27),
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
                    color: isDark ? tokens.cardBackgroundSoft : Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: tokens.shadowColor.withValues(alpha: isDark ? 0.15 : 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                    border: Border.all(
                      color: isDark
                          ? tokens.primaryAccent.withValues(alpha: 0.15)
                          : const Color(0xFFE4B007).withValues(alpha: 0.15),
                      width: 1.0,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.access_time_outlined,
                    color: isDark ? tokens.primaryAccent : const Color(0xFFC59B27),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // 1. Hero Card
          _HeroPrayerCard(
            entry: heroEntry,
            isToday: isToday,
            isActive: isToday && _isPrayerActive(heroEntry.name, activeWindow),
            timeRange: isToday && _isPrayerActive(heroEntry.name, activeWindow)
                ? heroState.currentPrayerRange
                : null,
          ),

          const SizedBox(height: 14),

          // 2. 2x2 Grid for the other 4 prayers
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _GridPrayerCard(
                      entry: otherEntries[0],
                      isToday: isToday,
                      isActive: isToday && _isPrayerActive(otherEntries[0].name, activeWindow),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _GridPrayerCard(
                      entry: otherEntries[1],
                      isToday: isToday,
                      isActive: isToday && _isPrayerActive(otherEntries[1].name, activeWindow),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _GridPrayerCard(
                      entry: otherEntries[2],
                      isToday: isToday,
                      isActive: isToday && _isPrayerActive(otherEntries[2].name, activeWindow),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _GridPrayerCard(
                      entry: otherEntries[3],
                      isToday: isToday,
                      isActive: isToday && _isPrayerActive(otherEntries[3].name, activeWindow),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isHero(
    String name,
    bool isToday,
    PrayerWindowType? activeWindow,
    HomePrayerHeroState heroState,
  ) {
    if (!isToday) return name == 'fajr'; // Default to Fajr for other dates

    if (activeWindow != null) {
      final activeName = switch (activeWindow) {
        PrayerWindowType.fajr => 'fajr',
        PrayerWindowType.dhuhr => 'dhuhr',
        PrayerWindowType.asr => 'asr',
        PrayerWindowType.maghrib => 'maghrib',
        PrayerWindowType.isha => 'isha',
        _ => null,
      };
      if (activeName != null) return name == activeName;
    }

    final nextWindow = heroState.nextWindowType;
    if (nextWindow != null) {
      final nextName = switch (nextWindow) {
        PrayerWindowType.fajr => 'fajr',
        PrayerWindowType.dhuhr => 'dhuhr',
        PrayerWindowType.asr => 'asr',
        PrayerWindowType.maghrib => 'maghrib',
        PrayerWindowType.isha => 'isha',
        _ => null,
      };
      if (nextName != null) return name == nextName;
    }

    return name == 'fajr'; // Default
  }

  bool _isPrayerActive(String name, PrayerWindowType? activeType) {
    if (activeType == null) return false;
    return switch (name) {
      'fajr' => activeType == PrayerWindowType.fajr,
      'dhuhr' => activeType == PrayerWindowType.dhuhr,
      'asr' => activeType == PrayerWindowType.asr,
      'maghrib' => activeType == PrayerWindowType.maghrib,
      'isha' => activeType == PrayerWindowType.isha,
      _ => false,
    };
  }
}

class _HeroPrayerCard extends StatelessWidget {
  const _HeroPrayerCard({
    required this.entry,
    required this.isToday,
    required this.isActive,
    required this.timeRange,
  });

  final PrayerTimeEntry entry;
  final bool isToday;
  final bool isActive;
  final String? timeRange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final name = prayerNameLabel(l10n, entry.name);
    final materialLocalizations = MaterialLocalizations.of(context);
    final timeStr = materialLocalizations.formatTimeOfDay(entry.time);

    // Active or fallback colors
    final List<Color> gradientColors = isActive
        ? (isDark
            ? [const Color(0xFF382D15), const Color(0xFF1E180B)] // Deep dark gold
            : [const Color(0xFFFFF9E6), const Color(0xFFF7E9C3)]) // Premium light gold
        : (isDark
            ? [tokens.cardBackgroundSoft, tokens.cardBackgroundSoft]
            : [const Color(0xFFFAF9F6), const Color(0xFFF4F1E9)]);

    final borderColor = isActive
        ? (isDark ? tokens.primaryAccent.withValues(alpha: 0.6) : const Color(0xFFE4B007))
        : (isDark ? tokens.borderColor : const Color(0xFFE6E3DA).withValues(alpha: 0.5));

    final shadowColor = isActive
        ? (isDark ? tokens.primaryAccent.withValues(alpha: 0.15) : const Color(0xFFE4B007).withValues(alpha: 0.08))
        : Colors.transparent;

    final textColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFF7E6000))
        : tokens.textPrimary;

    final iconColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFFC59B27))
        : tokens.textSecondary;

    final subtitleColor = isActive
        ? (isDark ? tokens.primaryAccent.withValues(alpha: 0.7) : const Color(0xFF8F7015))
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
                      ? (isDark ? tokens.primaryAccent.withValues(alpha: 0.12) : const Color(0xFFFFF1CC))
                      : (isDark ? tokens.cardBackground : Colors.white),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive
                        ? (isDark ? tokens.primaryAccent.withValues(alpha: 0.3) : const Color(0xFFFFE599))
                        : (isDark ? tokens.borderColor : const Color(0xFFE6E3DA)),
                    width: 1.0,
                  ),
                ),
                child: Icon(
                  _iconForPrayer(entry.name),
                  color: iconColor,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),

              // Prayer details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Small status pill badge
                    if (isActive && isToday) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? tokens.primaryAccent.withValues(alpha: 0.2) : const Color(0xFFDCA100),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          l10n.activeNow.toUpperCase(),
                          style: textTheme.labelSmall?.copyWith(
                            color: isDark ? tokens.primaryAccent : Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ] else if (isToday) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? tokens.cardBackground : const Color(0xFFECE9E0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          l10n.upcoming.toUpperCase(),
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textSecondary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],

                    Text(
                      name,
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
                    if (isToday && isActive && timeRange != null)
                      Text(
                        timeRange!,
                        style: textTheme.bodySmall?.copyWith(
                          color: subtitleColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Text(
                        l10n.today,
                        style: textTheme.bodySmall?.copyWith(
                          color: subtitleColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),

              // Large starting time display
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _getFormattedTimeOnly(timeStr),
                    style: textTheme.headlineLarge?.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'serif',
                      fontSize: 32,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _getFormattedAmPmOnly(timeStr),
                    style: textTheme.labelSmall?.copyWith(
                      color: subtitleColor,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getFormattedTimeOnly(String fullTimeStr) {
    final parts = fullTimeStr.split(RegExp(r'\s+'));
    if (parts.isNotEmpty) return parts[0];
    return fullTimeStr;
  }

  String _getFormattedAmPmOnly(String fullTimeStr) {
    final parts = fullTimeStr.split(RegExp(r'\s+'));
    if (parts.length > 1) return parts.sublist(1).join(' ');
    return "";
  }

  IconData _iconForPrayer(String prayerName) {
    return switch (prayerName) {
      'fajr' => Icons.wb_twilight_outlined,
      'dhuhr' => Icons.light_mode_outlined,
      'asr' => Icons.wb_sunny_outlined,
      'maghrib' => Icons.wb_twilight_rounded,
      'isha' => Icons.nights_stay_outlined,
      _ => Icons.schedule_rounded,
    };
  }
}

class _GridPrayerCard extends StatelessWidget {
  const _GridPrayerCard({
    required this.entry,
    required this.isToday,
    required this.isActive,
  });

  final PrayerTimeEntry entry;
  final bool isToday;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final name = prayerNameLabel(l10n, entry.name);
    final materialLocalizations = MaterialLocalizations.of(context);
    final timeStr = materialLocalizations.formatTimeOfDay(entry.time);

    // Grid card colors
    final cardBg = isActive
        ? (isDark ? tokens.primaryAccent.withValues(alpha: 0.1) : const Color(0xFFFFFDF2))
        : (isDark ? tokens.cardBackgroundSoft : Colors.white);

    final borderColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFFE4B007))
        : (isDark ? tokens.borderColor : const Color(0xFFE6E3DA).withValues(alpha: 0.7));

    final iconColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFFC59B27))
        : (isDark ? tokens.textSecondary : const Color(0xFF486B5A));

    final textColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFFC59B27))
        : tokens.textPrimary;

    final timeColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFFC59B27))
        : tokens.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: isActive ? 1.5 : 1.0),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: tokens.primaryAccent.withValues(alpha: isDark ? 0.1 : 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          // Circular Icon badge
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isActive
                  ? (isDark ? tokens.primaryAccent.withValues(alpha: 0.12) : const Color(0xFFFFF1CC))
                  : (isDark ? tokens.cardBackground : const Color(0xFFF4F6F5)),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              _iconForPrayer(entry.name),
              color: iconColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),

          // Details Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: textColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  timeStr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: timeColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          if (isActive)
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Color(0xFFC59B27),
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }

  IconData _iconForPrayer(String prayerName) {
    return switch (prayerName) {
      'fajr' => Icons.wb_twilight_outlined,
      'dhuhr' => Icons.light_mode_outlined,
      'asr' => Icons.wb_sunny_outlined,
      'maghrib' => Icons.wb_twilight_rounded,
      'isha' => Icons.nights_stay_outlined,
      _ => Icons.schedule_rounded,
    };
  }
}
