import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'prayer_settings_repository.dart';
import 'prayer_settings_saver.dart';
import 'prayer_time_cache.dart';
import 'prayer_time_models.dart';

final prayerTimeServiceProvider = Provider<PrayerTimeService>((ref) {
  return PrayerTimeService();
});

final prayerTimesProvider =
    FutureProvider.family<PrayerTimesLoadResult?, DateTime>((ref, date) async {
      final settings = await ref.watch(prayerTimeSettingsProvider.future);
      if (!settings.hasLocation) {
        return null;
      }

      final cache = ref.watch(prayerTimeCacheRepositoryProvider);

      // a) Return today’s cached prayer time immediately if available
      final cached = await cache.getCachedPrayerTime(
        date: date,
        settings: settings,
      );
      if (cached != null) {
        bool isOffline = false;
        try {
          final result = await InternetAddress.lookup('api.aladhan.com');
          if (result.isEmpty || result[0].rawAddress.isEmpty) {
            isOffline = true;
          }
        } on SocketException catch (_) {
          isOffline = true;
        }

        if (!isOffline && cached.methodName.startsWith('Offline')) {
          Future.microtask(() async {
            try {
              final saver = ref.read(prayerSettingsSaverProvider);
              await saver.prefetchMonths(settings, 6);
              ref.invalidateSelf();
            } catch (_) {}
          });
        }

        return PrayerTimesLoadResult(
          times: cached,
          source: PrayerTimesSource.cache,
          isOfflineFallback: isOffline,
        );
      }

      // b) Try to refresh from API if internet is available
      try {
        final service = ref.read(prayerTimeServiceProvider);
        final fetched = await service.fetchPrayerTimes(
          date: date,
          settings: settings,
        );

        // c) Save refreshed result to cache
        await cache.savePrayerTimes([fetched], settings);
        return PrayerTimesLoadResult(
          times: fetched,
          source: PrayerTimesSource.api,
        );
      } catch (e) {
        // d) If no cache and API fails, return proper error state (throw)
        rethrow;
      }
    });

class PrayerTimeService {
  PrayerTimeService({HttpClient? client}) : _client = client ?? HttpClient();

  final HttpClient _client;

  Future<DailyPrayerTimes> fetchPrayerTimes({
    required DateTime date,
    required PrayerTimeSettings settings,
  }) async {
    final latitude = settings.latitude;
    final longitude = settings.longitude;
    if (latitude == null || longitude == null) {
      throw const PrayerTimeException('Prayer location is not configured.');
    }

    final uri =
        Uri.https('api.aladhan.com', '/v1/timings/${_formatApiDate(date)}', {
          'latitude': latitude.toStringAsFixed(6),
          'longitude': longitude.toStringAsFixed(6),
          'method': '${settings.calculationMethod.apiValue}',
          'school': '${settings.madhab.apiValue}',
          'latitudeAdjustmentMethod': '${settings.highLatitudeRule.apiValue}',
        });

    final request = await _client.getUrl(uri);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PrayerTimeException(
        'Prayer time API failed: ${response.statusCode}',
      );
    }

    return parseAladhanTimings(body, date);
  }

  Future<List<DailyPrayerTimes>> fetchMonthPrayerTimes({
    required int year,
    required int month,
    required PrayerTimeSettings settings,
  }) async {
    final latitude = settings.latitude;
    final longitude = settings.longitude;
    if (latitude == null || longitude == null) {
      throw const PrayerTimeException('Prayer location is not configured.');
    }

    final uri = Uri.https('api.aladhan.com', '/v1/calendar', {
      'latitude': latitude.toStringAsFixed(6),
      'longitude': longitude.toStringAsFixed(6),
      'month': month.toString(),
      'year': year.toString(),
      'method': '${settings.calculationMethod.apiValue}',
      'school': '${settings.madhab.apiValue}',
      'latitudeAdjustmentMethod': '${settings.highLatitudeRule.apiValue}',
    });

    final request = await _client.getUrl(uri);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PrayerTimeException(
        'Prayer time API failed: ${response.statusCode}',
      );
    }

    return parseAladhanCalendar(body);
  }
}

DailyPrayerTimes parseAladhanTimings(String body, DateTime fallbackDate) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, Object?>) {
    throw const PrayerTimeException('Prayer time response was invalid.');
  }

  final data = decoded['data'];
  if (data is! Map<String, Object?>) {
    throw const PrayerTimeException('Prayer time response had no data.');
  }

  return parseAladhanDayData(data, fallbackDate);
}

List<DailyPrayerTimes> parseAladhanCalendar(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, Object?>) {
    throw const PrayerTimeException('Prayer time response was invalid.');
  }

  final data = decoded['data'];
  if (data is! List) {
    throw const PrayerTimeException(
      'Prayer calendar response had no data list.',
    );
  }

  final list = <DailyPrayerTimes>[];
  for (final item in data) {
    if (item is Map<String, Object?>) {
      list.add(parseAladhanDayData(item, DateTime.now()));
    }
  }
  return list;
}

DailyPrayerTimes parseAladhanDayData(
  Map<String, Object?> dayData,
  DateTime fallbackDate,
) {
  final timings = dayData['timings'];
  if (timings is! Map<String, Object?>) {
    throw const PrayerTimeException('Prayer time response had no timings.');
  }

  final meta = dayData['meta'];
  final date = dayData['date'];
  final readableDate = date is Map<String, Object?>
      ? date['readable'] as String?
      : null;
  final method = meta is Map<String, Object?> ? meta['method'] : null;
  final methodName = method is Map<String, Object?>
      ? method['name'] as String?
      : null;
  final timezone = meta is Map<String, Object?>
      ? meta['timezone'] as String?
      : null;

  return DailyPrayerTimes(
    date: _parseReadableDate(readableDate) ?? fallbackDate,
    fajr: _parseTime(timings['Fajr']),
    sunrise: _parseTime(timings['Sunrise']),
    dhuhr: _parseTime(timings['Dhuhr']),
    asr: _parseTime(timings['Asr']),
    maghrib: _parseTime(timings['Maghrib']),
    isha: _parseTime(timings['Isha']),
    timezone: timezone ?? '',
    methodName: methodName ?? '',
  );
}

TimeOfDay _parseTime(Object? value) {
  if (value is! String) {
    throw const PrayerTimeException('Prayer time value was invalid.');
  }

  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value.trim());
  if (match == null) {
    throw const PrayerTimeException('Prayer time value was invalid.');
  }

  return TimeOfDay(
    hour: int.parse(match.group(1)!),
    minute: int.parse(match.group(2)!),
  );
}

DateTime? _parseReadableDate(String? value) {
  if (value == null || value.trim().isEmpty) {
    return null;
  }

  final parts = value.trim().split(RegExp(r'\s+'));
  if (parts.length != 3) {
    return null;
  }

  final day = int.tryParse(parts[0]);
  final month = _monthNumber(parts[1]);
  final year = int.tryParse(parts[2]);
  if (day == null || month == null || year == null) {
    return null;
  }

  return DateTime(year, month, day);
}

String _formatApiDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day-$month-${date.year}';
}

int? _monthNumber(String month) {
  return const {
    'Jan': 1,
    'Feb': 2,
    'Mar': 3,
    'Apr': 4,
    'May': 5,
    'Jun': 6,
    'Jul': 7,
    'Aug': 8,
    'Sep': 9,
    'Oct': 10,
    'Nov': 11,
    'Dec': 12,
  }[month];
}

class PrayerTimeException implements Exception {
  const PrayerTimeException(this.message);

  final String message;

  @override
  String toString() => message;
}
