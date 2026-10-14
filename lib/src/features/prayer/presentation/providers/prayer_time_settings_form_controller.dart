import 'package:flutter/material.dart';

import '../../data/prayer_time_models.dart';

class PrayerTimeSettingsFormController extends ChangeNotifier {
  final formKey = GlobalKey<FormState>();
  String? locationLabel;
  double? latitude;
  double? longitude;

  PrayerCalculationMethod method = PrayerCalculationMethod.karachi;
  PrayerMadhab madhab = PrayerMadhab.hanafi;
  HighLatitudeRule highLatitudeRule = HighLatitudeRule.angleBased;
  PrayerTimeOffsets offsets = PrayerTimeOffsets.defaults;
  String? _settingsSignature;
  bool saving = false;
  bool locating = false;

  void sync(PrayerTimeSettings settings) {
    final signature = [
      settings.locationLabel ?? '',
      settings.latitude?.toStringAsFixed(6) ?? '',
      settings.longitude?.toStringAsFixed(6) ?? '',
      settings.calculationMethod.name,
      settings.madhab.name,
      settings.highLatitudeRule.name,
      settings.offsets.toString(),
    ].join('|');

    if (_settingsSignature == signature) {
      return;
    }

    _settingsSignature = signature;
    locationLabel = settings.locationLabel;
    latitude = settings.latitude;
    longitude = settings.longitude;
    method = settings.calculationMethod;
    madhab = settings.madhab;
    highLatitudeRule = settings.highLatitudeRule;
    offsets = settings.offsets;
  }

  void setMethod(PrayerCalculationMethod value) {
    method = value;
    notifyListeners();
  }

  void setMadhab(PrayerMadhab value) {
    madhab = value;
    notifyListeners();
  }

  void setOffsets(PrayerTimeOffsets value) {
    offsets = value;
    notifyListeners();
  }

  void setHighLatitudeRule(HighLatitudeRule value) {
    highLatitudeRule = value;
    notifyListeners();
  }

  void setLocation({
    required String locationName,
    required double latitude,
    required double longitude,
  }) {
    locationLabel = locationName;
    this.latitude = latitude;
    this.longitude = longitude;
    notifyListeners();
  }

  void setSaving(bool value) {
    saving = value;
    notifyListeners();
  }

  void setLocating(bool value) {
    locating = value;
    notifyListeners();
  }

  PrayerTimeSettings toSettings() {
    return PrayerTimeSettings(
      latitude: latitude,
      longitude: longitude,
      locationLabel: locationLabel,
      calculationMethod: method,
      madhab: madhab,
      highLatitudeRule: highLatitudeRule,
      offsets: offsets,
    );
  }

  String? coordinateValidator(
    String? value, {
    required double min,
    required double max,
    required String message,
  }) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < min || parsed > max) {
      return message;
    }
    return null;
  }

  @override
  void dispose() {
    super.dispose();
  }
}
