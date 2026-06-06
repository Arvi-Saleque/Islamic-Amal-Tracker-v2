import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';

import '../../../shared/widgets/premium_widgets.dart';
import '../data/prayer_elapsed_sync_provider.dart';
import '../data/prayer_repository.dart';
import '../data/prayer_settings_repository.dart';
import '../data/prayer_time_models.dart';
import '../data/prayer_time_service.dart';
import 'helpers/location_setup_handler.dart';
import 'providers/selected_prayer_date_controller.dart';
import 'widgets/prayer_date_switcher.dart';
import 'widgets/prayer_helpers.dart';
import 'widgets/prayer_dashboard.dart';
import 'widgets/prayer_screen_header.dart';
import 'widgets/prayer_times_horizontal_card.dart';

final prayerScreenLogsProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, date) {
      ref.watch(prayerLogsForDateBootstrapProvider(date));
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(date);
    });

class PrayerScreen extends ConsumerWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedPrayerDateProvider);
    final bootstrap = ref.watch(
      prayerLogsForDateBootstrapProvider(selectedDate),
    );
    ref.watch(prayerElapsedPendingSyncProvider(selectedDate));
    final logsAsync = ref.watch(prayerScreenLogsProvider(selectedDate));

    final tokens = context.tokens;

    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final timesAsync = ref.watch(prayerTimesProvider(selectedDate));

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
            ref.invalidate(prayerScreenLogsProvider);
            ref.invalidate(prayerTimesProvider);
            ref.invalidate(prayerLogsForDateBootstrapProvider);
      },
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
            Widget buildContent({
              DailyPrayerTimes? times,
              bool isCached = false,
              bool isOffline = false,
            }) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!settings.hasLocation) ...[
                    const _PrayerScreenSetupCard(),
                    const SizedBox(height: AppSpacing.lg),
                  ] else if (isOffline) ...[
                    const _PrayerScreenOfflineCard(),
                    const SizedBox(height: AppSpacing.lg),
                  ] else if (times != null) ...[
                    if (isCached) ...[
                      _buildOfflineBadge(context),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    PrayerTimesHorizontalCard(date: selectedDate, times: times),
                    const SizedBox(height: AppSpacing.lg),
                  ],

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
            }

            if (!settings.hasLocation) {
              return buildContent();
            }

            // Location exists, now load times for the selected date
            return timesAsync.when(
              data: (loadResult) {
                if (loadResult == null) {
                  return buildContent(isOffline: true);
                }

                final isCached =
                    loadResult.source == PrayerTimesSource.cache &&
                    loadResult.isOfflineFallback;

                return buildContent(
                  times: loadResult.times,
                  isCached: isCached,
                );
              },
              error: (error, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumErrorCard(message: getLocalizedError(context, error)),
                  const SizedBox(height: AppSpacing.lg),
                  buildContent(), // Still show dashboard even if times fail
                ],
              ),
              loading: () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumLoadingCard(accentColor: tokens.prayer),
                  const SizedBox(height: AppSpacing.lg),
                  buildContent(), // Still show dashboard
                ],
              ),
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

class _PrayerScreenSetupCard extends ConsumerWidget {
  const _PrayerScreenSetupCard();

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
                        fontWeight: FontWeight.w900,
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
