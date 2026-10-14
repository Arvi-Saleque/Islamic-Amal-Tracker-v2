import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/prayer_location_service.dart';
import '../../data/prayer_settings_saver.dart';
import '../../data/prayer_time_service.dart';
import '../../data/prayer_time_zone.dart';
import 'selected_prayer_date_controller.dart';

final prayerLocationControllerProvider =
    NotifierProvider<PrayerLocationController, bool>(
      PrayerLocationController.new,
    );

class PrayerLocationController extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> fetchLocation() async {
    if (state) return;
    state = true;
    try {
      final locationService = PrayerLocationService();
      final result = await locationService.getCurrentPosition();

      final saver = ref.read(prayerSettingsSaverProvider);
      await saver.saveLocation(
        latitude: result.position.latitude,
        longitude: result.position.longitude,
        locationLabel: result.locationName ?? '',
        timezone: await currentDeviceTimeZone(),
      );

      final date = ref.read(selectedPrayerDateProvider);
      ref.invalidate(prayerTimesProvider(date));
    } finally {
      state = false;
    }
  }
}
