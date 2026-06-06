import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'prayer_settings_repository.dart';
import 'prayer_time_cache.dart';
import 'prayer_time_models.dart';
import 'prayer_time_service.dart';

enum PrayerSettingsSaveErrorType { internetRequired, prefetchFailed, unknown }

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
    cacheRepository: ref.watch(prayerTimeCacheRepositoryProvider),
    prayerService: ref.watch(prayerTimeServiceProvider),
  );
});

class PrayerSettingsSaver {
  PrayerSettingsSaver({
    required PrayerSettingsRepository settingsRepository,
    required PrayerTimeCacheRepository cacheRepository,
    required PrayerTimeService prayerService,
  }) : _settingsRepository = settingsRepository,
       _cacheRepository = cacheRepository,
       _prayerService = prayerService;

  final PrayerSettingsRepository _settingsRepository;
  final PrayerTimeCacheRepository _cacheRepository;
  final PrayerTimeService _prayerService;

  Future<void> saveSettings(PrayerTimeSettings newSettings) async {
    try {
      // Attempt to prefetch first
      await prefetchMonths(newSettings, 6);
    } catch (e) {
      final count = await _cacheRepository.getFutureCachedDaysCount(
        fromDate: DateTime.now(),
        settings: newSettings,
      );
      if (count == 0) {
        if (e is PrayerSettingsException) {
          rethrow;
        }
        throw PrayerSettingsException(
          PrayerSettingsSaveErrorType.internetRequired,
          "Internet required to update prayer times for this location/method: $e",
        );
      }
    }

    // Save settings to database
    await _settingsRepository.savePrayerTimeSettings(newSettings);
  }

  Future<void> saveLocation({
    required double latitude,
    required double longitude,
    required String locationLabel,
  }) async {
    final currentSettings = await _settingsRepository.getPrayerTimeSettings();
    final newSettings = currentSettings.copyWith(
      latitude: latitude,
      longitude: longitude,
      locationLabel: locationLabel,
    );

    try {
      // Attempt to prefetch first
      await prefetchMonths(newSettings, 6);
    } catch (e) {
      final count = await _cacheRepository.getFutureCachedDaysCount(
        fromDate: DateTime.now(),
        settings: newSettings,
      );
      if (count == 0) {
        if (e is PrayerSettingsException) {
          rethrow;
        }
        throw PrayerSettingsException(
          PrayerSettingsSaveErrorType.internetRequired,
          "Internet required to update prayer times for this location/method: $e",
        );
      }
    }

    // Save location to database
    await _settingsRepository.savePrayerLocation(
      latitude: latitude,
      longitude: longitude,
      locationLabel: locationLabel,
    );
  }

  Future<void> saveSettingsOffline(
    PrayerTimeSettings newSettings,
    List<DailyPrayerTimes> calculatedTimes,
  ) async {
    // Save generated times to cache
    await _cacheRepository.savePrayerTimes(calculatedTimes, newSettings);
    // Save settings to database
    await _settingsRepository.savePrayerTimeSettings(newSettings);
  }

  Future<void> prefetchMonths(PrayerTimeSettings settings, int months) async {
    final today = DateTime.now();
    final monthsToFetch = <(int year, int month)>[];
    for (int i = 0; i < months; i++) {
      final targetDate = DateTime(today.year, today.month + i, 1);
      monthsToFetch.add((targetDate.year, targetDate.month));
    }

    final allFetchedTimes = <DailyPrayerTimes>[];
    Object? lastError;

    for (final (year, month) in monthsToFetch) {
      int retries = 3;
      while (retries > 0) {
        try {
          final monthTimes = await _prayerService.fetchMonthPrayerTimes(
            year: year,
            month: month,
            settings: settings,
          );
          allFetchedTimes.addAll(monthTimes);
          break; // Success, break retry loop and proceed
        } catch (e) {
          lastError = e;
          retries--;
          if (retries > 0) {
            await Future.delayed(const Duration(seconds: 1));
          }
        }
      }
    }

    if (allFetchedTimes.isNotEmpty) {
      await _cacheRepository.savePrayerTimes(allFetchedTimes, settings);
    } else if (lastError != null) {
      throw PrayerSettingsException(
        PrayerSettingsSaveErrorType.prefetchFailed,
        "Failed to prefetch prayer times: $lastError",
      );
    }

    final hasCoverage = await _cacheRepository.hasContiguousCachedRange(
      fromDate: today,
      days: 30,
      settings: settings,
    );

    if (!hasCoverage) {
      throw const PrayerSettingsException(
        PrayerSettingsSaveErrorType.internetRequired,
        "Internet required to update prayer times for this location/method.",
      );
    }
  }
}
