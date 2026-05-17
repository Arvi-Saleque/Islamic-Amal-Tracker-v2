import 'dart:async';

import 'package:geolocator/geolocator.dart';

class PrayerLocationService {
  Future<Position> getCurrentPosition() async {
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

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      ).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const PrayerLocationException(PrayerLocationError.locationTimeout);
    }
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
