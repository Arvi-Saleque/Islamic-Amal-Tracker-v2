import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/prayer_name_localizer.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/prayer_settings_repository.dart';
import '../../data/prayer_time_models.dart';
import '../../data/prayer_time_service.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../domain/prayer_window_resolver.dart';
import '../widgets/prayer_helpers.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

class AllPrayerTimesSheet extends ConsumerWidget {
  const AllPrayerTimesSheet({
    required this.date,
    required this.times,
    this.scrollController,
    super.key,
  });

  final DateTime date;
  final DailyPrayerTimes times;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Watch minute ticker for real-time highlighted slots
    final now = ref.watch(minuteTickerProvider);

    // Retrieve active location label from prayerTimeSettingsProvider
    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final locationLabel = switch (settingsAsync) {
      AsyncData(:final value) =>
        value.locationLabel?.isNotEmpty == true
            ? value.locationLabel!
            : l10n.prayerTimesUnavailable,
      _ => l10n.prayerTimesUnavailable,
    };

    final tomorrow = date.add(const Duration(days: 1));
    final tomorrowTimesAsync = ref.watch(prayerTimesProvider(tomorrow));
    final DailyPrayerTimes? tomorrowTimes = tomorrowTimesAsync.value?.times;

    const resolver = PrayerWindowResolver();
    final windows = resolver.resolveWindows(times, tomorrowTimes);

    // Determine current active fard prayer window if date is today
    final activeWindow = _isToday(now)
        ? resolver.resolveCurrentWindow(times, now, tomorrowTimes)?.type
        : null;

    final forbiddenWindows = windows.where((w) => w.isForbidden).toList();
    final rawNaflWindows = windows
        .where((w) => !w.isFard && !w.isForbidden)
        .toList();
    final naflWindows = <PrayerWindow>[];
    final seenNaflTypes = <PrayerWindowType>{};
    for (final w in rawNaflWindows) {
      if (seenNaflTypes.contains(w.type)) {
        continue;
      }
      seenNaflTypes.add(w.type);
      naflWindows.add(w);
    }

    return PremiumBottomSheet(
      controller: scrollController,
      title: l10n.prayerTimes,
      subtitle: locationLabel,
      children: [
        // 1. Daily Fard Prayers Title
        PremiumSectionTitle(label: l10n.fard.toUpperCase()),
        const SizedBox(height: AppSpacing.md),

        // Fard Prayers List
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: times.entries().length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final entry = times.entries()[index];
            final isActive =
                _isToday(now) && _isPrayerActive(entry.name, activeWindow);
            final timeRange = _getPrayerRange(
              entry,
              times,
              tomorrowTimes,
              context,
            );
            final localizedName = prayerNameLabel(l10n, entry.name);

            // Distinctive active style
            final List<Color> gradientColors = isActive
                ? [
                    tokens.primaryAccent.withValues(
                      alpha: isDark ? 0.15 : 0.15,
                    ),
                    tokens.primaryAccent.withValues(
                      alpha: isDark ? 0.05 : 0.03,
                    ),
                  ]
                : [tokens.cardBackgroundSoft, tokens.cardBackgroundSoft];

            final borderColor = isActive
                ? tokens.primaryAccent.withValues(alpha: 0.6)
                : tokens.borderColor.withValues(alpha: isDark ? 1.0 : 0.4);

            final textColor = isActive
                ? tokens.primaryAccent
                : tokens.textPrimary;

            final subtitleColor = isActive
                ? tokens.primaryAccent.withValues(alpha: 0.7)
                : tokens.textSecondary;

            final iconColor = isActive
                ? tokens.primaryAccent
                : tokens.textSecondary;

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  width: isActive ? 1.5 : 1.0,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: tokens.primaryAccent.withValues(
                            alpha: isDark ? 0.15 : 0.08,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isActive
                          ? tokens.primaryAccent.withValues(alpha: 0.12)
                          : tokens.cardBackground,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _iconForPrayer(entry.name),
                      color: iconColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localizedName,
                          style: textTheme.bodyLarge?.copyWith(
                            color: textColor,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          timeRange,
                          style: textTheme.bodySmall?.copyWith(
                            color: subtitleColor,
                            fontWeight: isActive
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primaryAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: tokens.primaryAccent.withValues(alpha: 0.4),
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        l10n.activeNow.toUpperCase(),
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.primaryAccent,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),

        const SizedBox(height: AppSpacing.xl),

        if (naflWindows.isNotEmpty) ...[
          PremiumSectionTitle(
            label: l10n.presetCategoryNaflPrayer.toUpperCase(),
          ),
          const SizedBox(height: AppSpacing.md),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: naflWindows.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final w = naflWindows[index];
              final isCurrent =
                  !now.isBefore(w.startTime) && now.isBefore(w.endTime);
              final name = PrayerNameLocalizer.localizeWindowType(
                context,
                w.type,
              );
              final localeCode = Localizations.localeOf(context).languageCode;
              final rangeStr = AppTimeFormatter.formatRange(
                w.startTime,
                w.endTime,
                localeCode,
              );

              final isTimelineActive = _isToday(now) && isCurrent;
              final activeColor = tokens.warningColor;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isTimelineActive
                      ? activeColor.withValues(alpha: isDark ? 0.12 : 0.06)
                      : (isDark
                            ? tokens.cardBackground
                            : tokens.cardBackgroundSoft),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isTimelineActive
                        ? activeColor.withValues(alpha: 0.6)
                        : tokens.borderColor.withValues(
                            alpha: isDark ? 1.0 : 0.4,
                          ),
                    width: isTimelineActive ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isTimelineActive
                            ? activeColor.withValues(alpha: 0.15)
                            : tokens.cardBackgroundSoft,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isTimelineActive
                              ? activeColor
                              : tokens.borderColor,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _iconForNafl(w.type),
                        color: isTimelineActive
                            ? activeColor
                            : tokens.textSecondary,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                name,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: isTimelineActive
                                      ? tokens.textPrimary
                                      : tokens.textSecondary,
                                  fontWeight: isTimelineActive
                                      ? FontWeight.w700
                                      : FontWeight.w700,
                                ),
                              ),
                              if (isTimelineActive) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: activeColor.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    l10n.presetCategoryNaflPrayer.toUpperCase(),
                                    style: textTheme.labelSmall?.copyWith(
                                      color: activeColor,
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            rangeStr,
                            style: textTheme.bodySmall?.copyWith(
                              color: isTimelineActive
                                  ? activeColor
                                  : tokens.textMuted,
                              fontWeight: isTimelineActive
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xl),
        ],

        if (forbiddenWindows.isNotEmpty) ...[
          PremiumSectionTitle(
            label: l10n.prayerForbiddenTimesTitle.toUpperCase(),
          ),
          const SizedBox(height: AppSpacing.md),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: forbiddenWindows.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final w = forbiddenWindows[index];
              final isCurrent =
                  !now.isBefore(w.startTime) && now.isBefore(w.endTime);
              final name = PrayerNameLocalizer.localizeWindowType(
                context,
                w.type,
              );
              final localeCode = Localizations.localeOf(context).languageCode;
              final rangeStr = AppTimeFormatter.formatRange(
                w.startTime,
                w.endTime,
                localeCode,
              );

              final isTimelineActive = _isToday(now) && isCurrent;
              final activeColor = tokens.dangerColor;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isTimelineActive
                      ? activeColor.withValues(alpha: isDark ? 0.12 : 0.06)
                      : (isDark
                            ? tokens.cardBackground
                            : tokens.cardBackgroundSoft),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isTimelineActive
                        ? activeColor.withValues(alpha: 0.6)
                        : tokens.borderColor.withValues(
                            alpha: isDark ? 1.0 : 0.4,
                          ),
                    width: isTimelineActive ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isTimelineActive
                            ? activeColor.withValues(alpha: 0.15)
                            : tokens.cardBackgroundSoft,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isTimelineActive
                              ? activeColor
                              : tokens.borderColor,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _iconForForbidden(w.type),
                        color: isTimelineActive
                            ? activeColor
                            : tokens.textSecondary,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                name,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: isTimelineActive
                                      ? tokens.textPrimary
                                      : tokens.textSecondary,
                                  fontWeight: isTimelineActive
                                      ? FontWeight.w700
                                      : FontWeight.w700,
                                ),
                              ),
                              if (isTimelineActive) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: activeColor.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    l10n.prayerForbiddenTimesTitle
                                        .toUpperCase(),
                                    style: textTheme.labelSmall?.copyWith(
                                      color: activeColor,
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            rangeStr,
                            style: textTheme.bodySmall?.copyWith(
                              color: isTimelineActive
                                  ? activeColor
                                  : tokens.textMuted,
                              fontWeight: isTimelineActive
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],

        // Generous bottom spacing to prevent bottom bar clipping
        const SizedBox(height: 48),
      ],
    );
  }

  bool _isToday(DateTime now) {
    return AppDateUtils.isSameDate(date, now);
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

  String _getPrayerRange(
    PrayerTimeEntry entry,
    DailyPrayerTimes times,
    DailyPrayerTimes? tomorrowTimes,
    BuildContext context,
  ) {
    final localeCode = Localizations.localeOf(context).languageCode;

    DateTime start = DateTime(2000, 1, 1, entry.time.hour, entry.time.minute);
    DateTime? end;

    switch (entry.name) {
      case 'fajr':
        end = DateTime(2000, 1, 1, times.sunrise.hour, times.sunrise.minute);
        break;
      case 'dhuhr':
        end = DateTime(2000, 1, 1, times.asr.hour, times.asr.minute);
        break;
      case 'asr':
        end = DateTime(2000, 1, 1, times.maghrib.hour, times.maghrib.minute);
        break;
      case 'maghrib':
        end = DateTime(2000, 1, 1, times.isha.hour, times.isha.minute);
        break;
      case 'isha':
        if (tomorrowTimes != null) {
          end = DateTime(
            2000,
            1,
            2,
            tomorrowTimes.fajr.hour,
            tomorrowTimes.fajr.minute,
          );
        } else {
          final matLoc = MaterialLocalizations.of(context);
          final formattedStart = matLoc.formatTimeOfDay(entry.time);
          return '$formattedStart - --:--';
        }
        break;
    }

    if (end != null) {
      return AppTimeFormatter.formatRange(start, end, localeCode);
    } else {
      final matLoc = MaterialLocalizations.of(context);
      return matLoc.formatTimeOfDay(entry.time);
    }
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

  IconData _iconForNafl(PrayerWindowType type) {
    return switch (type) {
      PrayerWindowType.tahajjudNight => Icons.auto_awesome_rounded,
      PrayerWindowType.ishraq => Icons.brightness_5_rounded,
      PrayerWindowType.chasht => Icons.brightness_high_rounded,
      _ => Icons.auto_awesome_rounded,
    };
  }

  IconData _iconForForbidden(PrayerWindowType type) {
    return switch (type) {
      PrayerWindowType.forbiddenSunrise => Icons.block_flipped,
      PrayerWindowType.forbiddenZawal => Icons.remove_circle_outline_rounded,
      PrayerWindowType.forbiddenSunset => Icons.do_not_disturb_alt_rounded,
      _ => Icons.block,
    };
  }
}

void showAllPrayerTimesSheet(
  BuildContext context,
  DateTime date,
  DailyPrayerTimes times,
) {
  final tokens = context.tokens;

  showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: tokens.bottomSheetBackground.withValues(alpha: 0),
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, controller) {
          return AllPrayerTimesSheet(
            date: date,
            times: times,
            scrollController: controller,
          );
        },
      );
    },
  );
}
