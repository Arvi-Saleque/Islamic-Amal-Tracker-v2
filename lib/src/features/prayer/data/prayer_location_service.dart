import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'bangladesh_locations.dart';

class PrayerLocationResult {
  const PrayerLocationResult({required this.position, this.locationName});

  final Position position;

  /// City/area name from reverse geocoding, or null if unavailable.
  final String? locationName;
}

class PrayerLocationService {
  Future<PrayerLocationResult> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const PrayerLocationException(
        PrayerLocationError.locationServicesDisabled,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const PrayerLocationException(PrayerLocationError.permissionDenied);
    }

    if (permission == LocationPermission.deniedForever) {
      throw const PrayerLocationException(
        PrayerLocationError.permissionDeniedForever,
      );
    }

    late Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          // City-level is enough for prayer times; the app holds only
          // approximate location permission on Android.
          accuracy: LocationAccuracy.low,
        ),
      ).timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const PrayerLocationException(PrayerLocationError.locationTimeout);
    }

    // The browser has no reverse geocoding: name the nearest town of the
    // app's own Bangladesh list instead (none when it is far away).
    if (kIsWeb) {
      return PrayerLocationResult(
        position: position,
        locationName: nearestBangladeshCityName(
          position.latitude,
          position.longitude,
        ),
      );
    }

    // Try reverse geocoding to get a human-readable city/area name.
    String? locationName;
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 10));
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        locationName = place.locality?.isNotEmpty == true
            ? place.locality
            : place.subAdministrativeArea?.isNotEmpty == true
            ? place.subAdministrativeArea
            : place.administrativeArea;
      }
    } catch (_) {
      // Geocoding is best-effort; failure is non-fatal.
    }

    return PrayerLocationResult(position: position, locationName: locationName);
  }
}

/// The nearest town of [bangladeshLocations] within [maxKm], or null.
String? nearestBangladeshCityName(
  double latitude,
  double longitude, {
  double maxKm = 40,
}) {
  String? best;
  var bestKm = maxKm;
  for (final division in bangladeshLocations) {
    for (final district in division.districts) {
      for (final city in district.cities) {
        final km = _distanceKm(
          latitude,
          longitude,
          city.latitude,
          city.longitude,
        );
        if (km <= bestKm) {
          bestKm = km;
          best = city.name;
        }
      }
    }
  }
  return best;
}

double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const earthKm = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return earthKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

enum PrayerLocationError {
  locationServicesDisabled,
  permissionDenied,
  permissionDeniedForever,
  locationTimeout,
}

class PrayerLocationException implements Exception {
  const PrayerLocationException(this.error);

  final PrayerLocationError error;
}
