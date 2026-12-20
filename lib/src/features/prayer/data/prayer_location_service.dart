import 'dart:async';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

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
