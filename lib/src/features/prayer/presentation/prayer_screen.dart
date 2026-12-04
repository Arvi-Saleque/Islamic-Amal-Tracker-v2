import '../../../../core/sync/application/app_sync_service.dart';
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
import 'providers/pending_location_setup_provider.dart';
import 'providers/selected_prayer_date_controller.dart';
import 'widgets/prayer_date_switcher.dart';
import 'widgets/prayer_helpers.dart';
import 'widgets/prayer_dashboard.dart';
import 'widgets/prayer_gender_choices.dart';
import 'widgets/prayer_screen_header.dart';
import 'widgets/prayer_times_horizontal_card.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import 'prayer_showcase.dart';

final prayerScreenLogsProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, date) {
      ref.watch(prayerLogsForDateBootstrapProvider(date));
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(date);
    });

class PrayerScreen extends ConsumerStatefulWidget {
  const PrayerScreen({super.key});

  @override
  ConsumerState<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends ConsumerState<PrayerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handlePrayerShowcaseStart();
      // Once, for people who had the app before "ভাই / বোন" existed.
      maybeAskPrayerGender(context, ref).catchError((Object error) {
        debugPrint('Prayer gender question failed: $error');
      });
    });
  }

  void _handlePrayerShowcaseStart() {
    final selectedDate = ref.read(selectedPrayerDateProvider);
    final logsAsync = ref.read(prayerScreenLogsProvider(selectedDate));

    // We must wait for data to load so that PrayerDashboard and KazaManager keys are in the widget tree
    if (logsAsync.isLoading || !logsAsync.hasValue) return;

    final settingsAsync = ref.read(prayerTimeSettingsProvider);
    if (settingsAsync.isLoading || !settingsAsync.hasValue) return;

    final hasLocation = settingsAsync.value!.hasLocation;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = PrayerShowcase.config(context, hasLocation: hasLocation);

    if (pendingReplay == ShowcaseTourId.prayer) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedPrayerDateProvider);

    // If data just finished loading, we might need to start the showcase
    ref.listen<AsyncValue<List<PrayerLog>>>(
      prayerScreenLogsProvider(selectedDate),
      (previous, next) {
        if (next.hasValue && !next.isLoading) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _handlePrayerShowcaseStart();
          });
        }
      },
    );

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (
      previous,
      next,
    ) {
      if (next == ShowcaseTourId.prayer) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _handlePrayerShowcaseStart();
        });
      }
    });

    final bootstrap = ref.watch(
      prayerLogsForDateBootstrapProvider(selectedDate),
    );
    ref.watch(prayerElapsedPendingSyncProvider(selectedDate));
    final logsAsync = ref.watch(prayerScreenLogsProvider(selectedDate));

    final tokens = context.tokens;

    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    // A widget's "Set location" tap from before a location was set.
    final pendingLocationSetup = ref.watch(pendingLocationSetupProvider);
    if (pendingLocationSetup &&
        settingsAsync.asData?.value.hasLocation == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(pendingLocationSetupProvider.notifier).set(false);
      });
    }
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
            Widget buildContent({DailyPrayerTimes? times}) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!settings.hasLocation) ...[
                    PrayerShowcase.buildTarget(
                      context,
                      stepIndex: 1,
                      hasLocation: false,
                      borderRadius: BorderRadius.circular(24),
                      child: const _PrayerScreenSetupCard(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ] else if (times != null) ...[
                    PrayerShowcase.buildTarget(
                      context,
                      stepIndex: 1,
                      borderRadius: BorderRadius.circular(24),
                      child: PrayerTimesHorizontalCard(
                        date: selectedDate,
                        times: times,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],

                  // B. Daily Prayer Checklist Tracker
                  bootstrap.when(
                    skipLoadingOnReload: true,
                    data: (_) => logsAsync.when(
                      skipLoadingOnReload: true,
                      data: (prayerLogs) {
                        final orderedLogs = sortPrayerLogs(prayerLogs);
                        return PrayerShowcase.buildTarget(
                          context,
                          stepIndex: 2,
                          hasLocation: settings.hasLocation,
                          child: PrayerDashboard(
                            logs: orderedLogs,
                            times: times,
                          ),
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
              // Calculated on the device: null only without a location,
              // which is handled above.
              data: (loadResult) => buildContent(times: loadResult?.times),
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
}

class _PrayerScreenSetupCard extends ConsumerWidget {
  const _PrayerScreenSetupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Came from a widget's "Set location": open the setup once.
    if (ref.watch(pendingLocationSetupProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || !ref.read(pendingLocationSetupProvider)) {
          return;
        }
        ref.read(pendingLocationSetupProvider.notifier).set(false);
        handleLocationSetupFlow(context, ref);
      });
    }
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
