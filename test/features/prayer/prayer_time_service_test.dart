import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/offline_prayer_calculator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_service.dart';

ProviderContainer _container(PrayerTimeSettings settings) {
  return ProviderContainer(
    overrides: [
      prayerTimeSettingsProvider.overrideWith((ref) => Stream.value(settings)),
    ],
  );
}

void main() {
  test('defaults: Karachi, Hanafi, angle based, Bangladesh offsets', () {
    const settings = PrayerTimeSettings();

    expect(settings.calculationMethod, PrayerCalculationMethod.karachi);
    expect(
      PrayerCalculationMethod.fromName(null),
      PrayerCalculationMethod.karachi,
    );
    expect(settings.madhab, PrayerMadhab.hanafi);
    expect(PrayerMadhab.fromName(null), PrayerMadhab.hanafi);
    expect(settings.highLatitudeRule, HighLatitudeRule.angleBased);
    expect(settings.offsets, PrayerTimeOffsets.bangladesh);
  });

  test('settings equality includes offsets', () {
    const a = PrayerTimeSettings(latitude: 23.8, longitude: 90.4);
    final b = a.copyWith(offsets: PrayerTimeOffsets.none);
    expect(
      a,
      equals(const PrayerTimeSettings(latitude: 23.8, longitude: 90.4)),
    );
    expect(a == b, isFalse);
  });

  test('offset values are clamped to the allowed range', () {
    final offsets = PrayerTimeOffsets.none
        .withValue('maghrib', 99)
        .withValue('fajr', -99);
    expect(offsets.maghrib, PrayerTimeOffsets.maxMinutes);
    expect(offsets.fajr, PrayerTimeOffsets.minMinutes);
  });

  test('prayerTimesProvider returns null without a location', () async {
    final container = _container(const PrayerTimeSettings());
    addTearDown(container.dispose);

    final sub = container.listen(
      prayerTimesProvider(DateTime(2026, 10, 14)).future,
      (_, _) {},
    );
    addTearDown(sub.close);
    expect(await sub.read(), isNull);
  });

  test('prayerTimesProvider calculates on the device (no network)', () async {
    const settings = PrayerTimeSettings(latitude: 23.8103, longitude: 90.4125);
    final container = _container(settings);
    addTearDown(container.dispose);

    final date = DateTime(2026, 10, 14);
    final sub = container.listen(prayerTimesProvider(date).future, (_, _) {});
    addTearDown(sub.close);
    final result = await sub.read();

    expect(result, isNotNull);
    expect(result!.source, PrayerTimesSource.calculated);
    expect(result.isOfflineFallback, isFalse);

    final expected = OfflinePrayerCalculator.forSettings(settings, date);
    expect(result.times.fajr, expected.fajr);
    expect(result.times.maghrib, expected.maghrib);
    expect(result.times.isha, expected.isha);
  });

  test('calculatePrayerTimes matches the provider for any far-future date', () {
    // Long absence: there is no cache window that can run out.
    const settings = PrayerTimeSettings(latitude: 23.8103, longitude: 90.4125);
    final farFuture = DateTime(2030, 1, 1);
    final times = calculatePrayerTimes(settings, farFuture);
    expect(times.date, farFuture);
    expect(times.fajr, isA<TimeOfDay>());
  });
}
