import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/prayer_settings_repository.dart';
import '../data/prayer_time_models.dart';
import '../data/prayer_time_service.dart';
import 'helpers/location_setup_handler.dart';
import 'prayer_time_settings_panel.dart';
import 'widgets/prayer_helpers.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

class PrayerTimesCard extends ConsumerWidget {
  const PrayerTimesCard({required this.date, super.key, this.compact = false});

  final DateTime date;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final times = ref.watch(prayerTimesProvider(date));
    final locationLabel = switch (ref.watch(prayerTimeSettingsProvider)) {
      AsyncData(:final value) => value.locationLabel,
      _ => null,
    };
    final tokens = context.tokens;

    return times.when(
      data: (loadResult) {
        if (loadResult == null) {
          return _PrayerTimesSetupCard(compact: compact);
        }

        return _PrayerTimesContent(
          times: loadResult.times,
          compact: compact,
          locationLabel: locationLabel,
          jumuah: ref.watch(jumuahOnDateProvider(date)),
        );
      },
      error: (error, _) =>
          PremiumErrorCard(message: getLocalizedError(context, error)),
      loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
    );
  }
}

class _PrayerTimesSetupCard extends ConsumerWidget {
  const _PrayerTimesSetupCard({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.prayer,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PremiumRoundIconBadge(
                icon: Icons.location_off_outlined,
                accent: tokens.prayer,
                size: AppIconSizes.badge,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.prayerTimesNotConfiguredTitle,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PremiumPillButton(
              label: l10n.prayerTimesSetLocationButton,
              onPressed: () => handleLocationSetupFlow(context, ref),
              accentColor: tokens.prayer,
              leadingIcon: Icons.my_location_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerTimesContent extends StatelessWidget {
  const _PrayerTimesContent({
    required this.times,
    required this.compact,
    this.locationLabel,
    this.jumuah = false,
  });

  final DailyPrayerTimes times;
  final bool compact;
  final String? locationLabel;

  /// A brother's Friday: Dhuhr is named Jumu'ah.
  final bool jumuah;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.prayer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: Icons.schedule_rounded,
                accent: tokens.prayer,
                size: AppIconSizes.badge,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.prayerTimes,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (locationLabel case final String label
                        when label.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        label,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final entry in times.entries())
                PremiumMetricChip(
                  icon: _iconForPrayer(entry.name),
                  label: prayerNameLabel(
                    l10n,
                    entry.name,
                    jumuah: jumuah,
                  ),
                  value: _formatTime(context, entry.time),
                  accent: tokens.prayer,
                  orientation: compact ? Axis.vertical : Axis.horizontal,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

void showPrayerTimeSettings(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;

  showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: tokens.bottomSheetBackground.withValues(alpha: 0),
    builder: (context) {
      return SafeArea(
        child: PremiumBottomSheet(
          title: l10n.prayerTimeSettingsTitle,
          subtitle: l10n.prayerTimeSettingsDescription,
          children: const [PrayerTimeSettingsPanel()],
        ),
      );
    },
  );
}

String _formatTime(BuildContext context, TimeOfDay time) {
  final materialLocalizations = MaterialLocalizations.of(context);
  return materialLocalizations.formatTimeOfDay(time);
}

IconData _iconForPrayer(String prayerName) {
  return switch (prayerName) {
    'fajr' => Icons.wb_twilight_rounded,
    'dhuhr' => Icons.wb_sunny_outlined,
    'asr' => Icons.brightness_6_outlined,
    'maghrib' => Icons.nights_stay_outlined,
    'isha' => Icons.dark_mode_outlined,
    _ => Icons.schedule_rounded,
  };
}
