import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/prayer_settings_repository.dart';
import '../data/prayer_time_models.dart';
import '../data/prayer_time_service.dart';
import 'prayer_time_settings_panel.dart';
import 'widgets/prayer_helpers.dart';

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
        );
      },
      error: (error, _) =>
          PremiumErrorCard(message: getLocalizedError(context, error)),
      loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
    );
  }
}

class _PrayerTimesSetupCard extends StatelessWidget {
  const _PrayerTimesSetupCard({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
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
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.prayerTimesNotConfiguredSubtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        height: AppLineHeights.normal,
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
              onPressed: () => showPrayerTimeSettings(context),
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
  });

  final DailyPrayerTimes times;
  final bool compact;
  final String? locationLabel;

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
                        fontWeight: FontWeight.w900,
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
                  label: _prayerNameLabel(l10n, entry.name),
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

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: tokens.bottomSheetBackground.withValues(alpha: 0),
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, controller) {
          return PremiumBottomSheet(
            controller: controller,
            title: l10n.prayerTimeSettingsTitle,
            subtitle: l10n.prayerTimeSettingsDescription,
            children: const [PrayerTimeSettingsPanel()],
          );
        },
      );
    },
  );
}

String _formatTime(BuildContext context, TimeOfDay time) {
  final materialLocalizations = MaterialLocalizations.of(context);
  return materialLocalizations.formatTimeOfDay(time);
}

String _prayerNameLabel(AppLocalizations l10n, String prayerName) {
  return switch (prayerName) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => prayerName,
  };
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
