import 'package:flutter/material.dart';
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
tz.TZDateTime prayerWallClockDateTime({
  required DateTime date,
  required TimeOfDay time,
  required String? timezone,
  int offsetMinutes = 0,
  tz.Location? fallback,
}) {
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
