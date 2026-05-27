import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';

import '../../../shared/providers/minute_ticker_provider.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/prayer_repository.dart';
import '../data/prayer_settings_repository.dart';
import '../data/prayer_time_models.dart';
import '../data/prayer_time_service.dart';
import 'prayer_times_card.dart';
import 'providers/selected_prayer_date_controller.dart';
import 'widgets/prayer_date_switcher.dart';
import 'widgets/prayer_helpers.dart';
import 'widgets/prayer_dashboard.dart';
import 'widgets/prayer_screen_header.dart';
import 'widgets/prayer_times_horizontal_card.dart';

final prayerScreenBootstrapProvider = FutureProvider.family<void, DateTime>((
  ref,
  date,
) async {
  await ref.watch(databaseSeedProvider.future);
  final jumuahTrackingEnabled = await ref.watch(
    jumuahTrackingEnabledProvider.future,
  );
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(
        date,
        jumuahTrackingEnabled: jumuahTrackingEnabled,
      );
});

final prayerScreenLogsProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, date) {
      ref.watch(prayerScreenBootstrapProvider(date));
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(date);
    });

class PrayerScreen extends ConsumerWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedPrayerDateProvider);
    final bootstrap = ref.watch(prayerScreenBootstrapProvider(selectedDate));
    final logsAsync = ref.watch(prayerScreenLogsProvider(selectedDate));

    final tokens = context.tokens;

    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final timesAsync = ref.watch(prayerTimesProvider(selectedDate));

    return PremiumPageScaffold(
      children: [
        // 1. Header
        PrayerScreenHeader(selectedDate: selectedDate),
        const SizedBox(height: AppSpacing.lg),

        // Date Switcher
        PrayerDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),

        // 2. Main Content based on Settings state
        settingsAsync.when(
          data: (settings) {
            if (!settings.hasLocation) {
              // Setup location prompt
              return const _PrayerScreenSetupCard();
            }

            // Location exists, now load times for the selected date
            return timesAsync.when(
              data: (loadResult) {
                if (loadResult == null) {
                  // Offline & No cache
                  return const _PrayerScreenOfflineCard();
                }

                final times = loadResult.times;
                final tomorrowDate = selectedDate.add(const Duration(days: 1));
                final tomorrowTimes = ref
                    .watch(prayerTimesProvider(tomorrowDate))
                    .asData
                    ?.value
                    ?.times;
                final isCached =
                    loadResult.source == PrayerTimesSource.cache &&
                    loadResult.isOfflineFallback;

                // Ready! Display components
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ElapsedPendingPrayerSync(
                      date: selectedDate,
                      times: times,
                      tomorrowTimes: tomorrowTimes,
                    ),
                    if (isCached) ...[
                      _buildOfflineBadge(context),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    // Card 3: Horizontal Prayer Times Card
                    PrayerTimesHorizontalCard(date: selectedDate, times: times),
                    const SizedBox(height: AppSpacing.lg),

                    // B. Daily Prayer Checklist Tracker
                    bootstrap.when(
                      skipLoadingOnReload: true,
                      data: (_) => logsAsync.when(
                        skipLoadingOnReload: true,
                        data: (prayerLogs) {
                          final orderedLogs = sortPrayerLogs(prayerLogs);
                          return PrayerDashboard(
                            logs: orderedLogs,
                            times: times,
                          );
                        },
                        error: (error, _) => PremiumErrorCard(
                          message: getLocalizedError(context, error),
                        ),
                        loading: () =>
                            PremiumLoadingCard(accentColor: tokens.prayer),
                      ),
                      error: (error, _) => PremiumErrorCard(
                        message: getLocalizedError(context, error),
                      ),
                      loading: () =>
                          PremiumLoadingCard(accentColor: tokens.prayer),
                    ),
                  ],
                );
              },
              error: (error, _) =>
                  PremiumErrorCard(message: getLocalizedError(context, error)),
              loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
            );
          },
          error: (error, _) =>
              PremiumErrorCard(message: getLocalizedError(context, error)),
          loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
        ),
      ],
    );
  }

  Widget _buildOfflineBadge(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.warningColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: tokens.warningColor.withValues(alpha: 0.2),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.wifi_off_rounded,
            color: tokens.warningColor,
            size: AppIconSizes.sm,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            l10n.prayerOfflineBadge,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.warningColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ElapsedPendingPrayerSync extends ConsumerStatefulWidget {
  const _ElapsedPendingPrayerSync({
    required this.date,
    required this.times,
    this.tomorrowTimes,
  });

  final DateTime date;
  final DailyPrayerTimes times;
  final DailyPrayerTimes? tomorrowTimes;

  @override
  ConsumerState<_ElapsedPendingPrayerSync> createState() =>
      _ElapsedPendingPrayerSyncState();
}

class _ElapsedPendingPrayerSyncState
    extends ConsumerState<_ElapsedPendingPrayerSync> {
  String? _lastSyncKey;

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(minuteTickerProvider);
    final syncKey = [
      widget.date.toIso8601String(),
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
      widget.tomorrowTimes?.date.toIso8601String(),
    ].join(':');

    if (_lastSyncKey != syncKey) {
      _lastSyncKey = syncKey;
      Future.microtask(() async {
        if (!mounted) return;
        await ref
            .read(prayerRepositoryProvider)
            .markElapsedPendingFardPrayersMissed(
              date: widget.date,
              times: widget.times,
              tomorrowTimes: widget.tomorrowTimes,
              now: now,
            );
      });
    }

    return const SizedBox.shrink();
  }
}

class _PrayerScreenSetupCard extends StatelessWidget {
  const _PrayerScreenSetupCard();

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
          const SizedBox(height: AppSpacing.lg),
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

class _PrayerScreenOfflineCard extends ConsumerWidget {
  const _PrayerScreenOfflineCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.dangerColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PremiumRoundIconBadge(
                icon: Icons.cloud_off_outlined,
                accent: tokens.dangerColor,
                size: AppIconSizes.badge,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.homePrayerTimesOfflineUnavailable,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.homePrayerTimesNoInternetSubtitle,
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
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PremiumPillButton(
              label: l10n.homePrayerTimesNoInternetRetry,
              onPressed: () {
                final date = ref.read(selectedPrayerDateProvider);
                ref.invalidate(prayerTimesProvider(date));
              },
              accentColor: tokens.prayer,
              leadingIcon: Icons.refresh_rounded,
            ),
          ),
        ],
      ),
    );
  }
}
