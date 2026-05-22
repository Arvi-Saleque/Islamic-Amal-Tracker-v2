import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'prayer_settings_repository.dart';
import 'prayer_time_cache.dart';
import 'prayer_time_models.dart';
import 'prayer_time_service.dart';

enum PrayerSettingsSaveErrorType {
  internetRequired,
  prefetchFailed,
  unknown,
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
    cacheRepository: ref.watch(prayerTimeCacheRepositoryProvider),
    prayerService: ref.watch(prayerTimeServiceProvider),
  );
});

class PrayerSettingsSaver {
  PrayerSettingsSaver({
    required PrayerSettingsRepository settingsRepository,
    required PrayerTimeCacheRepository cacheRepository,
    required PrayerTimeService prayerService,
  })  : _settingsRepository = settingsRepository,
        _cacheRepository = cacheRepository,
        _prayerService = prayerService;

  final PrayerSettingsRepository _settingsRepository;
  final PrayerTimeCacheRepository _cacheRepository;
  final PrayerTimeService _prayerService;

  Future<void> saveSettings(PrayerTimeSettings newSettings) async {
    final offline = await _checkIsOffline();
    if (offline) {
      final count = await _cacheRepository.getFutureCachedDaysCount(
        fromDate: DateTime.now(),
        settings: newSettings,
      );
      if (count == 0) {
        throw const PrayerSettingsException(
          PrayerSettingsSaveErrorType.internetRequired,
          "Internet required to update prayer times for this location/method.",
        );
      }
    } else {
      // If online, perform immediate prefetch BEFORE saving
      await _prefetch45Days(newSettings);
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

    final offline = await _checkIsOffline();
    if (offline) {
      final count = await _cacheRepository.getFutureCachedDaysCount(
        fromDate: DateTime.now(),
        settings: newSettings,
      );
      if (count == 0) {
        throw const PrayerSettingsException(
          PrayerSettingsSaveErrorType.internetRequired,
          "Internet required to update prayer times for this location/method.",
        );
      }
    } else {
      // If online, perform immediate prefetch BEFORE saving
      await _prefetch45Days(newSettings);
    }

    // Save location to database
    await _settingsRepository.savePrayerLocation(
      latitude: latitude,
      longitude: longitude,
      locationLabel: locationLabel,
    );
  }

  Future<bool> _checkIsOffline() async {
    try {
      final result = await InternetAddress.lookup('api.aladhan.com')
          .timeout(const Duration(seconds: 2));
      return result.isEmpty || result.first.address.isEmpty;
    } catch (_) {
      return true;
    }
  }

  Future<void> _prefetch45Days(PrayerTimeSettings settings) async {
    final today = DateTime.now();
    final monthsToFetch = <(int year, int month)>[];
    for (int i = 0; i <= 45; i++) {
      final day = today.add(Duration(days: i));
      final pair = (day.year, day.month);
      if (!monthsToFetch.contains(pair)) {
        monthsToFetch.add(pair);
      }
    }

    final allFetchedTimes = <DailyPrayerTimes>[];
    Object? lastError;

    for (final (year, month) in monthsToFetch) {
      try {
        final monthTimes = await _prayerService.fetchMonthPrayerTimes(
          year: year,
          month: month,
          settings: settings,
        );
        allFetchedTimes.addAll(monthTimes);
      } catch (e) {
        lastError = e;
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
