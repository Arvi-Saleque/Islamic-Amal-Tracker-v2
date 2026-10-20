import 'package:flutter/material.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

bool _timeZonesInitialized = false;

void ensurePrayerTimeZonesInitialized() {
  if (_timeZonesInitialized) return;
  String? previousLocalName;
  try {
    previousLocalName = tz.local.name;
  } catch (_) {
    // The timezone environment has not been initialized in this isolate yet.
  }
  tz_data.initializeTimeZones();
  if (previousLocalName != null) {
    try {
      tz.setLocalLocation(tz.getLocation(previousLocalName));
    } catch (_) {
      // The timezone package defaults to UTC when no device zone was set yet.
    }
  }
  _timeZonesInitialized = true;
}

/// Resolves the IANA timezone attached to a prayer-time result.
///
/// Empty or unknown identifiers retain the caller's fallback so older cached
/// rows continue to work without changing their previous device-local meaning.
tz.Location resolvePrayerTimeLocation(
  String? timezone, {
  tz.Location? fallback,
}) {
  ensurePrayerTimeZonesInitialized();
  final identifier = timezone?.trim() ?? '';
  if (identifier.isNotEmpty) {
    try {
      return tz.getLocation(identifier);
    } catch (_) {
      // Fall through for legacy or malformed cached timezone identifiers.
    }
  }
  return fallback ?? tz.local;
}

/// Builds the absolute instant represented by a prayer wall-clock time.
///
/// An empty [timezone] means the times follow the device clock (no location
/// zone was saved), so the instant is taken from the device-local wall clock;
/// this stays correct even before `tz.local` has been set up.
tz.TZDateTime prayerWallClockDateTime({
  required DateTime date,
  required TimeOfDay time,
  required String? timezone,
  int offsetMinutes = 0,
  tz.Location? fallback,
}) {
  if ((timezone?.trim() ?? '').isEmpty) {
    ensurePrayerTimeZonesInitialized();
    final deviceLocal = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).add(Duration(minutes: offsetMinutes));
    return tz.TZDateTime.from(deviceLocal, fallback ?? tz.local);
  }
  final location = resolvePrayerTimeLocation(timezone, fallback: fallback);
  final base = tz.TZDateTime(
    location,
    date.year,
    date.month,
    date.day,
    time.hour,
    time.minute,
  );
  return offsetMinutes == 0 ? base : base.add(Duration(minutes: offsetMinutes));
}

/// The device's IANA timezone, or `null` when it cannot be read.
///
/// Saved with a GPS location so prayer times stay in that location's zone.
Future<String?> currentDeviceTimeZone() async {
  try {
    final identifier = (await FlutterTimezone.getLocalTimezone()).identifier;
    return identifier.trim().isEmpty ? null : identifier;
  } catch (_) {
    return null;
  }
}

/// Makes [identifier] the local zone (`tz.local`) after the device zone
/// changed. Returns `false` and keeps the old zone when it is unknown.
bool applyDeviceTimeZone(String identifier) {
  ensurePrayerTimeZonesInitialized();
  try {
    tz.setLocalLocation(tz.getLocation(identifier));
    return true;
  } catch (_) {
    return false;
  }
}

/// Whether [timezone] is a known IANA zone name.
bool isKnownPrayerTimeZone(String? timezone) {
  final identifier = timezone?.trim() ?? '';
  if (identifier.isEmpty) return false;
  ensurePrayerTimeZonesInitialized();
  try {
    tz.getLocation(identifier);
    return true;
  } catch (_) {
    return false;
  }
}
