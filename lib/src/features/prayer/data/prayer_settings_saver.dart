import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'offline_prayer_calculator.dart';
import 'prayer_settings_repository.dart';
import 'prayer_time_models.dart';

enum PrayerSettingsSaveErrorType {
  /// The settings could not be used to calculate prayer times
  /// (e.g. invalid coordinates). Saving never needs internet, because prayer
  /// times are calculated on the device.
  invalidSettings,
}

class PrayerSettingsException implements Exception {
  const PrayerSettingsException(this.type, [this.message]);

  final PrayerSettingsSaveErrorType type;
  final String? message;

  @override
  String toString() => message ?? 'PrayerSettingsException: $type';
}

final prayerSettingsSaverProvider = Provider<PrayerSettingsSaver>((ref) {
  return PrayerSettingsSaver(
    settingsRepository: ref.watch(prayerSettingsRepositoryProvider),
  );
});

/// Validates and saves prayer settings.
///
/// Prayer times are calculated on the device from these settings whenever
/// they are needed, so there is nothing to download or cache and saving works
/// fully offline.
class PrayerSettingsSaver {
  PrayerSettingsSaver({required PrayerSettingsRepository settingsRepository})
    : _settingsRepository = settingsRepository;

  final PrayerSettingsRepository _settingsRepository;

  Future<void> saveSettings(PrayerTimeSettings newSettings) async {
    _validate(newSettings);
    await _settingsRepository.savePrayerTimeSettings(newSettings);
  }

  /// Saves a new location. Pass the location's IANA [timezone] when known
  /// (the device zone for a GPS fix); `null` keeps the saved one.
  Future<void> saveLocation({
    required double latitude,
    required double longitude,
    required String locationLabel,
    String? timezone,
  }) async {
    final currentSettings = await _settingsRepository.getPrayerTimeSettings();
    _validate(
      currentSettings.copyWith(
        latitude: latitude,
        longitude: longitude,
        locationLabel: locationLabel,
        timezone: timezone,
      ),
    );

    await _settingsRepository.savePrayerLocation(
      latitude: latitude,
      longitude: longitude,
      locationLabel: locationLabel,
      timezone: timezone,
    );
  }

  /// Makes sure the settings produce valid prayer times before persisting
  /// them, so a bad location can never leave the app without times.
  void _validate(PrayerTimeSettings settings) {
    if (!settings.hasLocation) return;
    try {
      OfflinePrayerCalculator.forSettings(settings, DateTime.now());
    } catch (e) {
      throw PrayerSettingsException(
        PrayerSettingsSaveErrorType.invalidSettings,
        'Prayer times could not be calculated for this location: $e',
      );
    }
  }
}
