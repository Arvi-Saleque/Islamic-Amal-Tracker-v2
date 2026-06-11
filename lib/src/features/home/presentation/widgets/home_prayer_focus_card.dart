import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/prayer_name_localizer.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

import '../../../prayer/presentation/helpers/location_setup_handler.dart';

class HomePrayerFocusCard extends ConsumerWidget {
  const HomePrayerFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homePrayerHeroProvider);
    return _PrayerFocusCardSurface(
      state: state,
      onRetry: () {
        ref.read(homePrayerHeroProvider.notifier).refreshPrayerTimesOnly();
      },
      onUpdateLocation: () {
        ref.read(homePrayerHeroProvider.notifier).forceLocationFetch();
      },
    );
  }
}

class _PrayerFocusCardSurface extends StatelessWidget {
  const _PrayerFocusCardSurface({
    required this.state,
    required this.onRetry,
    required this.onUpdateLocation,
  });

  final HomePrayerHeroState state;
  final VoidCallback onRetry;
  final VoidCallback onUpdateLocation;

  @override
  Widget build(BuildContext context) {
    final summary = state.summary;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      child: InkWell(
        onTap: () => context.go('/prayer'),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.homePrayerCardBackground,
                tokens.homePrayerCardBackground.withValues(alpha: 0.92),
              ],
            ),
            border: Border.all(
              color: tokens.primaryAccent.withValues(alpha: 0.22),
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.status == HomePrayerHeroStatus.ready &&
                  state.isOfflineCache) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.homePrayerCardMuted.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: tokens.homePrayerCardMuted.withValues(
                          alpha: 0.3,
                        ),
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_off_outlined,
                          color: tokens.homePrayerCardText.withValues(
                            alpha: 0.7,
                          ),
                          size: 11,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.homePrayerTimesOfflineSaved,
                          style: TextStyle(
                            color: tokens.homePrayerCardText.withValues(
                              alpha: 0.7,
                            ),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _HeroMessagePanel(
                      state: state,
                      onRetry: onRetry,
                      onUpdateLocation: onUpdateLocation,
                    ),
                  ),
                  if (state.status == HomePrayerHeroStatus.ready) ...[
                    const SizedBox(width: 14),
                    _ForbiddenTimesInsidePrayerCard(state: state),
                  ],
                ],
              ),
              if (summary.prayers.isNotEmpty) ...[
                const SizedBox(height: 16),
                _PrayerChipsRow(
                  prayers: summary.prayers,
                  nextWindowType: state.nextWindowType,
                  times: state.times,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroMessagePanel extends StatelessWidget {
  const _HeroMessagePanel({
    required this.state,
    required this.onRetry,
    required this.onUpdateLocation,
  });

  final HomePrayerHeroState state;
  final VoidCallback onRetry;
  final VoidCallback onUpdateLocation;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      HomePrayerHeroStatus.notConfigured => const _SetupPrompt(),
      HomePrayerHeroStatus.loading => const _PrayerTimesLoadingPanel(),
      HomePrayerHeroStatus.ready => _NextPrayerPanel(state: state),
      HomePrayerHeroStatus.error => _PrayerTimesErrorPanel(
        errorType: state.errorType,
        onRetry: onRetry,
        onUpdateLocation: onUpdateLocation,
      ),
      HomePrayerHeroStatus.noMoreToday => const _NoMorePrayersPanel(),
      HomePrayerHeroStatus.locationDisabled => _LocationDisabledPanel(
        onRetry: onUpdateLocation,
      ),
      HomePrayerHeroStatus.permissionDenied => _PermissionDeniedPanel(
        onRetry: onUpdateLocation,
      ),
      HomePrayerHeroStatus.noInternet => _NoInternetPanel(
        errorType: state.errorType,
        onRetry: onRetry,
        onUpdateLocation: onUpdateLocation,
      ),
    };
  }
}

class _PrayerTimesLoadingPanel extends StatelessWidget {
  const _PrayerTimesLoadingPanel();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: tokens.primaryAccent,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.homePrayerTimesFetchingToday,
          style: TextStyle(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _NextPrayerPanel extends StatelessWidget {
  const _NextPrayerPanel({required this.state});

  final HomePrayerHeroState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final nextWindow = state.nextWindowType;
    final currentWindow = state.currentWindowType;

    if (nextWindow == null || currentWindow == null) {
      return const SizedBox.shrink();
    }

    final scheduledTime = state.nextPrayerTime;
    if (scheduledTime == null) return const SizedBox.shrink();

    final currentRange = state.currentPrayerRange ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.prayerTimes.toUpperCase(),
          style: TextStyle(
            color: tokens.homePrayerCardMuted,
            letterSpacing: 0.8,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              _HalfRingProgressIndicator(
                progress: state.currentWindowProgress ?? 0.0,
                prayerName: PrayerNameLocalizer.localizeWindowType(
                  context,
                  currentWindow,
                ),
                timeRange: currentRange,
                isForbidden:
                    currentWindow == PrayerWindowType.forbiddenSunrise ||
                    currentWindow == PrayerWindowType.forbiddenSunset ||
                    currentWindow == PrayerWindowType.forbiddenZawal,
              ),
              const SizedBox(height: 12),
              _CountdownPillSection(state: state),
            ],
          ),
        ),
      ],
    );
  }
}

class _CountdownPillSection extends StatelessWidget {
  const _CountdownPillSection({required this.state});

  final HomePrayerHeroState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final nextWindow = state.nextWindowType;
    final scheduledTime = state.nextPrayerTime;

    if (nextWindow == null || scheduledTime == null) {
      return const SizedBox.shrink();
    }

    final countdownStr = AppTimeFormatter.formatCountdown(l10n, scheduledTime);

    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: tokens.homePrayerCardText.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.access_time_rounded,
              color: tokens.homePrayerCardText,
              size: 13.5,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 9.5),
                  children: [
                    TextSpan(
                      text: l10n.prayerNextIn(
                        PrayerNameLocalizer.localizeWindowType(
                          context,
                          nextWindow,
                        ),
                      ),
                      style: TextStyle(
                        color: tokens.homePrayerCardMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(text: '\n'),
                    TextSpan(
                      text: countdownStr,
                      style: TextStyle(
                        color: tokens.homePrayerCardText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerTimesErrorPanel extends StatelessWidget {
  const _PrayerTimesErrorPanel({
    this.errorType,
    required this.onRetry,
    required this.onUpdateLocation,
  });

  final HomePrayerHeroError? errorType;
  final VoidCallback onRetry;
  final VoidCallback onUpdateLocation;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    String errorMessage;
    if (errorType == HomePrayerHeroError.locationTimeout) {
      errorMessage = l10n.locationTimeout;
    } else if (errorType == HomePrayerHeroError.networkError) {
      errorMessage = l10n.homePrayerTimesNoInternetSubtitle;
    } else if (errorType == HomePrayerHeroError.settingsChangeRequired) {
      errorMessage = l10n.homePrayerTimesOfflineSettingsChangeRequired;
    } else {
      errorMessage = l10n.homePrayerTimesCheckConnectionSettings;
    }

    final isSettingsChange =
        errorType == HomePrayerHeroError.settingsChangeRequired;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.cloud_off_outlined,
          color: tokens.homePrayerCardMuted,
          size: 24,
        ),
        const SizedBox(height: 8),
        Text(
          isSettingsChange
              ? l10n.homePrayerTimesOfflineUnavailable
              : l10n.homePrayerTimesUnableToLoad,
          style: TextStyle(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          errorMessage,
          style: TextStyle(color: tokens.homePrayerCardMuted, fontSize: 10.5),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.homePrayerCardText,
                foregroundColor: tokens.homePrayerCardBackground,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.homePrayerTimesRetry,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: onUpdateLocation,
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.homePrayerCardText,
                side: BorderSide(color: tokens.homePrayerCardMuted),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.homePrayerTimesUpdateLocation,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NoMorePrayersPanel extends StatelessWidget {
  const _NoMorePrayersPanel();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.homeNextPrayer.toUpperCase(),
          style: TextStyle(
            color: tokens.homePrayerCardMuted,
            letterSpacing: 0.8,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 8),
        Icon(
          Icons.check_circle_outline_rounded,
          color: tokens.primaryAccent,
          size: 24,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.homeAllPrayersCompleted,
          style: TextStyle(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SetupPrompt extends ConsumerWidget {
  const _SetupPrompt();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.mosque_outlined,
          color: tokens.homePrayerCardMuted,
          size: 24,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.prayerTimesNotConfiguredTitle,
          style: TextStyle(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => handleLocationSetupFlow(context, ref),
          style: ElevatedButton.styleFrom(
            backgroundColor: tokens.homePrayerCardText,
            foregroundColor: tokens.homePrayerCardBackground,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            l10n.prayerTimesSetLocationButton,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _LocationDisabledPanel extends StatelessWidget {
  const _LocationDisabledPanel({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.location_off_outlined,
          color: tokens.homePrayerCardMuted,
          size: 24,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.locationServicesDisabled,
          style: TextStyle(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.homePrayerTimesLocationGPSPrompt,
          style: TextStyle(color: tokens.homePrayerCardMuted, fontSize: 10.5),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.homePrayerCardText,
                foregroundColor: tokens.homePrayerCardBackground,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.homePrayerTimesGPSRetry,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => Geolocator.openLocationSettings(),
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.homePrayerCardText,
                side: BorderSide(color: tokens.homePrayerCardMuted),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.homePrayerTimesOpenSettings,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PermissionDeniedPanel extends StatelessWidget {
  const _PermissionDeniedPanel({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.no_accounts_outlined,
          color: tokens.homePrayerCardMuted,
          size: 24,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.locationPermissionDenied,
          style: TextStyle(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.homePrayerTimesPermissionPrompt,
          style: TextStyle(color: tokens.homePrayerCardMuted, fontSize: 10.5),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton(
              onPressed: () async {
                final permission = await Geolocator.requestPermission();
                if (permission == LocationPermission.whileInUse ||
                    permission == LocationPermission.always) {
                  onRetry();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.homePrayerCardText,
                foregroundColor: tokens.homePrayerCardBackground,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.homePrayerTimesPermissionGrant,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => Geolocator.openAppSettings(),
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.homePrayerCardText,
                side: BorderSide(color: tokens.homePrayerCardMuted),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.homePrayerTimesOpenSettings,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NoInternetPanel extends StatelessWidget {
  const _NoInternetPanel({
    this.errorType,
    required this.onRetry,
    required this.onUpdateLocation,
  });
  final HomePrayerHeroError? errorType;
  final VoidCallback onRetry;
  final VoidCallback onUpdateLocation;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final title = errorType == HomePrayerHeroError.settingsChangeRequired
        ? l10n.homePrayerTimesOfflineUnavailable
        : l10n.homePrayerTimesNoInternetTitle;

    final subtitle = errorType == HomePrayerHeroError.settingsChangeRequired
        ? l10n.homePrayerTimesOfflineSettingsChangeRequired
        : l10n.homePrayerTimesNoInternetSubtitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.cloud_off_outlined,
          color: tokens.homePrayerCardMuted,
          size: 24,
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(color: tokens.homePrayerCardMuted, fontSize: 10.5),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.homePrayerCardText,
                foregroundColor: tokens.homePrayerCardBackground,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.homePrayerTimesNoInternetRetry,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: onUpdateLocation,
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.homePrayerCardText,
                side: BorderSide(color: tokens.homePrayerCardMuted),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.homePrayerTimesUpdateLocation,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ForbiddenTimesInsidePrayerCard extends StatelessWidget {
  const _ForbiddenTimesInsidePrayerCard({required this.state});

  final HomePrayerHeroState state;

  @override
  Widget build(BuildContext context) {
    final times = state.times;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;

    // Fallback if timings aren't loaded yet
    String sunriseRange = '--:--';
    String zawalRange = '--:--';
    String sunsetRange = '--:--';

    if (times != null) {
      const resolver = PrayerWindowResolver();
      final (:sunrise, :zawal, :sunset) = resolver.resolveForbiddenWindows(
        times,
      );

      sunriseRange = AppTimeFormatter.formatRange(
        sunrise.startTime,
        sunrise.endTime,
        localeCode,
      );
      zawalRange = AppTimeFormatter.formatRange(
        zawal.startTime,
        zawal.endTime,
        localeCode,
      );
      sunsetRange = AppTimeFormatter.formatRange(
        sunset.startTime,
        sunset.endTime,
        localeCode,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.prayerForbiddenTimesTitle,
          style: TextStyle(
            color: tokens.primaryAccent,
            letterSpacing: 0.8,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        _ForbiddenTimeCardItem(
          icon: Icons.wb_twilight_rounded,
          label: l10n.prayerForbiddenSunrise,
          time: sunriseRange,
        ),
        const SizedBox(height: 14),
        _ForbiddenTimeCardItem(
          icon: Icons.wb_sunny_rounded,
          label: l10n.prayerForbiddenZawal,
          time: zawalRange,
        ),
        const SizedBox(height: 14),
        _ForbiddenTimeCardItem(
          icon: Icons.nights_stay_rounded,
          label: l10n.prayerForbiddenSunset,
          time: sunsetRange,
        ),
      ],
    );
  }
}

class _ForbiddenTimeCardItem extends StatelessWidget {
  const _ForbiddenTimeCardItem({
    required this.icon,
    required this.label,
    required this.time,
  });

  final IconData icon;
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: tokens.primaryAccent),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: tokens.homePrayerCardMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              time,
              style: TextStyle(
                color: tokens.homePrayerCardText,
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PrayerChipsRow extends StatelessWidget {
  const _PrayerChipsRow({
    required this.prayers,
    this.nextWindowType,
    this.times,
  });

  final List<HomePrayerItem> prayers;
  final PrayerWindowType? nextWindowType;
  final DailyPrayerTimes? times;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      children: [
        Divider(
          color: tokens.homePrayerCardText.withValues(alpha: 0.15),
          height: 1,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < prayers.length; i++) ...[
              if (i > 0) const _PrayerDivider(),
              Expanded(
                child: _PrayerStatusColumn(
                  item: prayers[i],
                  isNext:
                      nextWindowType != null &&
                      prayers[i].type.name.toLowerCase() ==
                          _prayerNameFromWindowType(
                            nextWindowType!,
                          ).toLowerCase(),
                  times: times,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PrayerDivider extends StatelessWidget {
  const _PrayerDivider();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: 1,
      height: 38,
      color: tokens.homePrayerCardText.withValues(alpha: 0.15),
    );
  }
}

class _PrayerStatusColumn extends StatelessWidget {
  const _PrayerStatusColumn({
    required this.item,
    required this.isNext,
    this.times,
  });

  final HomePrayerItem item;
  final bool isNext;
  final DailyPrayerTimes? times;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isPerformed =
        item.status == FardStatus.prayed || item.status == FardStatus.kaza;

    Widget statusWidget;
    if (isPerformed) {
      statusWidget = Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: tokens.primaryAccent, width: 1.5),
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: tokens.primaryAccent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      );
    } else {
      statusWidget = Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: tokens.homePrayerCardMuted, width: 1.5),
        ),
      );
    }

    String timeStr = '--:--';
    final localTimes = times;
    if (localTimes != null) {
      TimeOfDay? tod;
      switch (item.type) {
        case HomePrayerType.fajr:
          tod = localTimes.fajr;
          break;
        case HomePrayerType.dhuhr:
        case HomePrayerType.jumuah:
          tod = localTimes.dhuhr;
          break;
        case HomePrayerType.asr:
          tod = localTimes.asr;
          break;
        case HomePrayerType.maghrib:
          tod = localTimes.maghrib;
          break;
        case HomePrayerType.isha:
          tod = localTimes.isha;
          break;
      }
      final localeCode = Localizations.localeOf(context).languageCode;
      timeStr = AppTimeFormatter.formatTimeOfDay(tod, localeCode);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        statusWidget,
        const SizedBox(height: 6),
        Text(
          PrayerNameLocalizer.localize(context, item.type.name),
          style: TextStyle(
            color: isPerformed
                ? tokens.primaryAccent
                : tokens.homePrayerCardText,
            fontSize: 10.5,
            fontWeight: isPerformed ? FontWeight.bold : FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          timeStr,
          style: TextStyle(
            color: isPerformed
                ? tokens.primaryAccent
                : tokens.homePrayerCardMuted,
            fontSize: 9.5,
            fontWeight: isPerformed ? FontWeight.w700 : FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

String _prayerNameFromWindowType(PrayerWindowType type) {
  switch (type) {
    case PrayerWindowType.fajr:
      return 'fajr';
    case PrayerWindowType.dhuhr:
      return 'dhuhr';
    case PrayerWindowType.asr:
      return 'asr';
    case PrayerWindowType.maghrib:
      return 'maghrib';
    case PrayerWindowType.isha:
      return 'isha';
    default:
      return '';
  }
}

class _HalfRingProgressIndicator extends StatelessWidget {
  const _HalfRingProgressIndicator({
    required this.progress,
    required this.prayerName,
    required this.timeRange,
    this.isForbidden = false,
  });

  final double progress;
  final String prayerName;
  final String timeRange;
  final bool isForbidden;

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
                        color: isForbidden
                            ? (Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFFEF5350)
                                  : const Color(0xFFD32F2F))
                            : tokens.homePrayerCardText,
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
                        fontSize: 9.5,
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

    canvas.drawArc(
      rect,
      math.pi, // Start angle: PI (180 degrees)
      math.pi, // Sweep angle: PI (180 degrees)
      false,
      trackPaint,
    );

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
