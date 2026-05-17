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

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
      ),
    );
  }
}

enum PrayerLocationError {
  locationServicesDisabled,
  permissionDenied,
  permissionDeniedForever,
}

class PrayerLocationException implements Exception {
  const PrayerLocationException(this.error);

  final PrayerLocationError error;
}
