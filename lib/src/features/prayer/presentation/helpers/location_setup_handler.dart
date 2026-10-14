import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:location/location.dart' as loc;

import '../../../../core/localization/generated/app_localizations.dart';
import '../../data/bangladesh_locations.dart';
import '../../data/prayer_location_service.dart';
import '../../data/prayer_notification_scheduler.dart';
import '../../data/prayer_settings_repository.dart';
import '../../data/prayer_settings_saver.dart';
import '../../data/prayer_time_service.dart';
import '../../data/prayer_time_zone.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../sheets/bd_location_selector_sheet.dart';
import '../sheets/location_method_selector_sheet.dart';

Future<void> handleLocationSetupFlow(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final scaffoldMessenger = ScaffoldMessenger.of(context);

  final method = await showLocationMethodSelector(context);
  if (method == null) return;

  if (method == LocationSetupMethod.manual) {
    if (context.mounted) {
      _openLocationSelector(context, ref, scaffoldMessenger, l10n);
    }
    return;
  }

  // 1. Check and request location permission for GPS
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    if (context.mounted) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.locationServicesDisabled ?? 'Location permission denied',
          ),
        ),
      );
    }
    return;
  }

  // 3. Check Location Service
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();

  if (!serviceEnabled) {
    final location = loc.Location();
    final requested = await location.requestService();
    if (!requested) {
      if (context.mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(
              l10n.locationServicesDisabled ?? 'Location services disabled',
            ),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () => Geolocator.openLocationSettings(),
            ),
          ),
        );
      }
      return;
    }
  }

  try {
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text(l10n.settingUpLocationFeedback),
        duration: const Duration(seconds: 3),
      ),
    );

    final locationService = PrayerLocationService();
    final result = await locationService.getCurrentPosition();

    final currentSettings = await ref
        .read(prayerSettingsRepositoryProvider)
        .getPrayerTimeSettings();
    final newSettings = currentSettings.copyWith(
      latitude: result.position.latitude,
      longitude: result.position.longitude,
      locationLabel: result.locationName ?? 'Current Location',
      timezone: await currentDeviceTimeZone(),
    );

    // Prayer times are calculated on the device, so this works offline too.
    await ref.read(prayerSettingsSaverProvider).saveSettings(newSettings);

    // Keep the saved location even if reminder delivery cannot be refreshed.
    final reminderOutcome = await runPrayerWindowReschedule(() async {
      final rules = await ref
          .read(reminderRepositoryProvider)
          .getPrayerRelativeRules();
      return ref
          .read(prayerNotificationSchedulerProvider)
          .scheduleIfNeeded(
            settings: newSettings,
            prayerRelativeRules: rules,
            force: true,
          );
    });

    // Invalidate providers
    ref.invalidate(prayerTimeSettingsProvider);
    ref.invalidate(prayerTimesProvider);

    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text(
          reminderOutcome.hasPartialFailure
              ? l10n.prayerSettingsSavedReminderUpdateFailed
              : l10n.prayerTimeSettingsSaved,
        ),
      ),
    );
  } catch (e) {
    if (context.mounted) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(l10n.locationGpsFetchFailedManualFallback)),
      );
    }
  }
}

void _openLocationSelector(
  BuildContext context,
  WidgetRef ref,
  ScaffoldMessengerState scaffoldMessenger,
  AppLocalizations l10n,
) {
  showBdLocationSelector(context, (selectedCity) async {
    try {
      final currentSettings = await ref
          .read(prayerSettingsRepositoryProvider)
          .getPrayerTimeSettings();
      final newSettings = currentSettings.copyWith(
        latitude: selectedCity.latitude,
        longitude: selectedCity.longitude,
        locationLabel: selectedCity.name,
        timezone: bangladeshTimezone,
      );

      await ref.read(prayerSettingsSaverProvider).saveSettings(newSettings);

      // Keep the saved location even if reminder delivery cannot be refreshed.
      final reminderOutcome = await runPrayerWindowReschedule(() async {
        final rules = await ref
            .read(reminderRepositoryProvider)
            .getPrayerRelativeRules();
        return ref
            .read(prayerNotificationSchedulerProvider)
            .scheduleIfNeeded(
              settings: newSettings,
              prayerRelativeRules: rules,
              force: true,
            );
      });

      // Invalidate providers
      ref.invalidate(prayerTimeSettingsProvider);
      ref.invalidate(prayerTimesProvider);

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            reminderOutcome.hasPartialFailure
                ? l10n.prayerSettingsSavedReminderUpdateFailed
                : l10n.prayerTimeSettingsSaved,
          ),
        ),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(l10n.homePrayerTimesUnableToLoad)),
      );
    }
  });
}
