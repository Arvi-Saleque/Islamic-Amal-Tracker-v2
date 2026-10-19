import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/home_widget_update_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('iam/prayer_widget');
  final scheduleCalls = <MethodCall>[];
  var failNextSchedule = false;

  DailyPrayerTimes timesFor(DateTime date) => DailyPrayerTimes(
    date: date,
    fajr: const TimeOfDay(hour: 4, minute: 40),
    sunrise: const TimeOfDay(hour: 5, minute: 55),
    dhuhr: const TimeOfDay(hour: 11, minute: 50),
    asr: const TimeOfDay(hour: 15, minute: 50),
    maghrib: const TimeOfDay(hour: 17, minute: 37),
    isha: const TimeOfDay(hour: 18, minute: 52),
    timezone: '',
    methodName: 'Karachi',
  );

  final containers = <ProviderContainer>[];

  HomeWidgetUpdateService serviceFor({required bool isAndroid}) {
    final container = ProviderContainer(
      overrides: [
        prayerTimesProvider.overrideWith((ref, date) async {
          return PrayerTimesLoadResult(
            times: timesFor(date),
            source: PrayerTimesSource.calculated,
          );
        }),
        homeWidgetUpdateServiceProvider.overrideWith(
          (ref) => HomeWidgetUpdateService(ref, isAndroid: isAndroid),
        ),
      ],
    );
    containers.add(container);
    return container.read(homeWidgetUpdateServiceProvider);
  }

  setUp(() {
    scheduleCalls.clear();
    failNextSchedule = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method != 'schedulePrayerWidgetRefreshes') return null;
          scheduleCalls.add(call);
          if (failNextSchedule) {
            failNextSchedule = false;
            throw PlatformException(code: 'SIMULATED_FAILURE');
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    for (final container in containers) {
      container.dispose();
    }
    containers.clear();
  });

  test('a failed native schedule is retried on the next refresh', () async {
    final service = serviceFor(isAndroid: true);
    failNextSchedule = true;

    await service.schedulePrayerWidgetRefreshes();
    expect(scheduleCalls, hasLength(1));

    // Same times as before, but the first call never reached native code,
    // so it must be sent again.
    await service.schedulePrayerWidgetRefreshes();
    expect(scheduleCalls, hasLength(2));
    expect(
      scheduleCalls[1].arguments,
      equals(scheduleCalls[0].arguments),
    );
  });

  test('an accepted schedule is not sent again for the same times', () async {
    final service = serviceFor(isAndroid: true);
    await service.schedulePrayerWidgetRefreshes();
    await service.schedulePrayerWidgetRefreshes();

    expect(scheduleCalls, hasLength(1));
  });

  test('does nothing off Android', () async {
    final offAndroid = serviceFor(isAndroid: false);

    await offAndroid.schedulePrayerWidgetRefreshes();

    expect(scheduleCalls, isEmpty);
  });
}
