import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:location/location.dart' as loc;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../prayer/data/prayer_location_service.dart';
import '../../../prayer/data/bangladesh_locations.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_settings_saver.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/offline_prayer_calculator.dart';
import '../../../prayer/presentation/sheets/bd_location_selector_sheet.dart';
import '../models/onboarding_prayer_setup_mode.dart';
import '../widgets/onboarding_choice_card.dart';
import '../widgets/onboarding_primary_button.dart';
import '../widgets/onboarding_secondary_button.dart';

class LocationStep extends ConsumerStatefulWidget {
  const LocationStep({
    required this.selectedMode,
    required this.onSelected,
    super.key,
  });

  final OnboardingPrayerSetupMode selectedMode;
  final ValueChanged<OnboardingPrayerSetupMode> onSelected;

  @override
  ConsumerState<LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends ConsumerState<LocationStep> {
  var _locating = false;
  _LocationStatus? _status;

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      children: [
        Text(
          l10n.onboardingLocationTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.onboardingLocationBoldMessage,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _LocationMessageCard(
          icon: Icons.privacy_tip_outlined,
          message: l10n.onboardingLocationTrackingInfo,
          accent: tokens.infoColor,
        ),
        const SizedBox(height: AppSpacing.md),
        _LocationMessageCard(
          icon: Icons.notifications_paused_outlined,
          message: l10n.onboardingLocationDisabledWarning,
          accent: tokens.warningColor,
        ),
        const SizedBox(height: AppSpacing.xl),
        OnboardingChoiceCard(
          icon: Icons.gps_fixed_rounded,
          title: l10n.locationMethodGps,
          description: l10n.locationMethodGpsSubtitle,
          selected:
              widget.selectedMode ==
              OnboardingPrayerSetupMode.useCurrentLocation,
          onTap: _locating ? () {} : _useCurrentLocation,
          accent: tokens.prayerAccent,
        ),
        if (_locating) ...[
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(color: tokens.prayerAccent),
        ],
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.map_rounded,
          title: l10n.locationMethodManual,
          description: l10n.locationMethodManualSubtitle,
          selected: widget.selectedMode == OnboardingPrayerSetupMode.manual,
          onTap: _locating ? () {} : _useManualLocation,
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.location_off_outlined,
          title: l10n.onboardingSkipLocation,
          description: l10n.onboardingSkipLocationDescription,
          selected: widget.selectedMode == OnboardingPrayerSetupMode.skip,
          onTap: _skipLocation,
          accent: tokens.textMuted,
        ),
        if (_status != null) ...[
          const SizedBox(height: AppSpacing.md),
          _LocationStatusCard(
            status: _status!,
            onTryAgain: _useCurrentLocation,
            onSkip: _skipLocation,
          ),
        ],
      ],
    );
  }

  Future<void> _useCurrentLocation() async {
    final l10n = AppLocalizations.of(context);
    widget.onSelected(OnboardingPrayerSetupMode.useCurrentLocation);
    setState(() {
      _locating = true;
      _status = null;
    });

    try {
      // 1. Check and request location permission for GPS
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _status = _LocationStatus.denied(l10n.locationPermissionDenied);
        });
        return;
      }

      // 2. Check Location Service
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        final location = loc.Location();
        final requested = await location.requestService();
        if (!requested) {
          if (!mounted) return;
          setState(() {
            _status = _LocationStatus.denied(l10n.locationServicesDisabled);
          });
          return;
        }
      }

      // 3. Fetch position
      final locationService = PrayerLocationService();
      final result = await locationService.getCurrentPosition();

      final currentSettings = await ref
          .read(prayerSettingsRepositoryProvider)
          .getPrayerTimeSettings();
      final newSettings = currentSettings.copyWith(
        latitude: result.position.latitude,
        longitude: result.position.longitude,
        locationLabel: result.locationName ?? 'Current Location',
      );

      // Check connectivity
      final connectivityResults = await Connectivity().checkConnectivity();
      final hasInternet = connectivityResults.any(
        (result) => result != ConnectivityResult.none,
      );

      final saver = ref.read(prayerSettingsSaverProvider);

      if (hasInternet) {
        await saver.saveSettings(newSettings);
      } else {
        // Generate 6 months of prayer times locally offline using the adhan library
        final calculatedTimes = OfflinePrayerCalculator.calculateSixMonthsTimes(
          latitude: result.position.latitude,
          longitude: result.position.longitude,
          method: newSettings.calculationMethod,
          madhab: newSettings.madhab,
          highLatitudeRule: newSettings.highLatitudeRule,
          timezone: (await FlutterTimezone.getLocalTimezone()).identifier,
        );

        final markedTimes = calculatedTimes.map((t) {
          return DailyPrayerTimes(
            date: t.date,
            fajr: t.fajr,
            sunrise: t.sunrise,
            dhuhr: t.dhuhr,
            asr: t.asr,
            maghrib: t.maghrib,
            isha: t.isha,
            timezone: t.timezone,
            methodName: 'Offline: ${t.methodName}',
          );
        }).toList();

        await saver.saveSettingsOffline(newSettings, markedTimes);
      }

      // Invalidate settings and times providers so the changes propagate immediately
      ref.invalidate(prayerTimeSettingsProvider);
      ref.invalidate(prayerTimesProvider);

      if (!mounted) return;
      setState(() {
        _status = _LocationStatus.success(
          '${l10n.onboardingLocationSuccess} (${result.locationName ?? 'GPS'})',
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = _LocationStatus.denied('${l10n.locationError}: $e');
      });
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _useManualLocation() async {
    final l10n = AppLocalizations.of(context);
    showBdLocationSelector(context, (selectedCity) async {
      widget.onSelected(OnboardingPrayerSetupMode.manual);
      setState(() {
        _locating = true;
        _status = null;
      });

      try {
        final currentSettings = await ref
            .read(prayerSettingsRepositoryProvider)
            .getPrayerTimeSettings();
        final newSettings = currentSettings.copyWith(
          latitude: selectedCity.latitude,
          longitude: selectedCity.longitude,
          locationLabel: selectedCity.name,
        );

        // Check connectivity
        final connectivityResults = await Connectivity().checkConnectivity();
        final hasInternet = connectivityResults.any(
          (result) => result != ConnectivityResult.none,
        );

        final saver = ref.read(prayerSettingsSaverProvider);

        if (hasInternet) {
          await saver.saveSettings(newSettings);
        } else {
          // Generate 6 months of prayer times locally offline using the adhan library
          final calculatedTimes =
              OfflinePrayerCalculator.calculateSixMonthsTimes(
                latitude: selectedCity.latitude,
                longitude: selectedCity.longitude,
                method: newSettings.calculationMethod,
                madhab: newSettings.madhab,
                highLatitudeRule: newSettings.highLatitudeRule,
                timezone: bangladeshTimezone,
              );

          final markedTimes = calculatedTimes.map((t) {
            return DailyPrayerTimes(
              date: t.date,
              fajr: t.fajr,
              sunrise: t.sunrise,
              dhuhr: t.dhuhr,
              asr: t.asr,
              maghrib: t.maghrib,
              isha: t.isha,
              timezone: t.timezone,
              methodName: 'Offline: ${t.methodName}',
            );
          }).toList();

          await saver.saveSettingsOffline(newSettings, markedTimes);
        }

        // Invalidate settings and times providers so the changes propagate immediately
        ref.invalidate(prayerTimeSettingsProvider);
        ref.invalidate(prayerTimesProvider);

        if (!mounted) return;
        setState(() {
          _status = _LocationStatus.success(
            '${l10n.onboardingLocationSuccess} (${selectedCity.name})',
          );
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _status = _LocationStatus.denied(
            '${l10n.failedToConfigureLocationOffline}: $e',
          );
        });
      } finally {
        if (mounted) {
          setState(() => _locating = false);
        }
      }
    });
  }

  void _skipLocation() {
    widget.onSelected(OnboardingPrayerSetupMode.skip);
    setState(() => _status = null);
  }
}

class _LocationMessageCard extends StatelessWidget {
  const _LocationMessageCard({
    required this.icon,
    required this.message,
    required this.accent,
    this.child,
  });

  final IconData icon;
  final String message;
  final Color accent;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: EdgeInsets.all(tokens.cardPadding),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withValues(alpha: 0.08),
          tokens.cardBackground,
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: Color.alphaBlend(
            accent.withValues(alpha: 0.20),
            tokens.borderColor,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: AppIconSizes.md),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    height: AppLineHeights.normal,
                  ),
                ),
                ?child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationStatusCard extends StatelessWidget {
  const _LocationStatusCard({
    required this.status,
    required this.onTryAgain,
    required this.onSkip,
  });

  final _LocationStatus status;
  final VoidCallback onTryAgain;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final accent = status.success ? tokens.successColor : tokens.warningColor;

    return _LocationMessageCard(
      icon: status.success ? Icons.check_circle_outline : Icons.info_outline,
      message: status.message,
      accent: accent,
      child: status.success
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                OnboardingPrimaryButton(
                  label: l10n.onboardingLocationTryAgain,
                  onPressed: onTryAgain,
                  accent: tokens.prayerAccent,
                  icon: Icons.refresh_rounded,
                ),
                const SizedBox(height: AppSpacing.sm),
                OnboardingSecondaryButton(
                  label: l10n.onboardingSkipLocation,
                  onPressed: onSkip,
                ),
              ],
            ),
    );
  }
}

class _LocationStatus {
  const _LocationStatus._({required this.message, required this.success});

  factory _LocationStatus.success(String message) {
    return _LocationStatus._(message: message, success: true);
  }

  factory _LocationStatus.denied(String message) {
    return _LocationStatus._(message: message, success: false);
  }

  final String message;
  final bool success;
}
