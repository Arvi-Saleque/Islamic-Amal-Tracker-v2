import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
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
          // Header of the card (Title, Location, Clock badge)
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

          // Horizontal row of 5 compact prayer cards
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final entry in entries) ...[
                Expanded(
                  child: _PrayerItemCard(
                    entry: entry,
                    isActive: _isPrayerActive(entry.name, activeWindow),
                  ),
                ),
                if (entry != entries.last) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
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

class _PrayerItemCard extends StatelessWidget {
  const _PrayerItemCard({
    required this.entry,
    required this.isActive,
  });

  final PrayerTimeEntry entry;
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

    // Dynamic styles based on active status
    final cardBg = isActive
        ? (isDark ? tokens.primaryAccent.withValues(alpha: 0.1) : const Color(0xFFFFFDF2))
        : (isDark ? tokens.cardBackgroundSoft : Colors.white);

    final cardBorder = Border.all(
      color: isActive
          ? (isDark ? tokens.primaryAccent : const Color(0xFFE4B007))
          : (isDark ? tokens.borderColor : const Color(0xFFE6E3DA).withValues(alpha: 0.7)),
      width: isActive ? 1.5 : 1.0,
    );

    final iconColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFFC59B27))
        : (isDark ? tokens.textSecondary : const Color(0xFF486B5A));

    final textColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFFC59B27))
        : tokens.textPrimary;

    final timeColor = isActive
        ? (isDark ? tokens.primaryAccent : const Color(0xFFC59B27))
        : tokens.textSecondary;

    return Stack(
      children: [
        // Card container
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: cardBorder,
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Icon
              Icon(
                _iconForPrayer(entry.name),
                color: iconColor,
                size: 24,
              ),
              const SizedBox(height: 8),

              // Prayer Name
              Text(
                name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),

              // Prayer Time
              Text(
                timeStr,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: timeColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),

        // Golden/orange dot in the top-right corner if active
        if (isActive)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Color(0xFFC59B27),
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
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
