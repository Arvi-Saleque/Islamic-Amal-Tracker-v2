import 'package:timezone/timezone.dart' as tz;

import '../../prayer/data/prayer_time_zone.dart';

/// Minutes after 00:00 now, on the prayer location's clock (device clock
/// when no location zone is saved). Only meaningful when today is shown.
int plannerMinuteNow(DateTime deviceNow, String timezone) {
  if (timezone.trim().isEmpty) {
    return deviceNow.hour * 60 + deviceNow.minute;
  }
  final location = resolvePrayerTimeLocation(timezone);
  final local = tz.TZDateTime.from(deviceNow, location);
  return local.hour * 60 + local.minute;
}
