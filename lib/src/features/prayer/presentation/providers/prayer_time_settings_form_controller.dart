import 'package:flutter/material.dart';

import '../../data/prayer_time_models.dart';

class PrayerTimeSettingsFormController extends ChangeNotifier {
  final formKey = GlobalKey<FormState>();
  final locationController = TextEditingController();
  final latitudeController = TextEditingController();
  final longitudeController = TextEditingController();

  PrayerCalculationMethod method = PrayerCalculationMethod.muslimWorldLeague;
  PrayerMadhab madhab = PrayerMadhab.standard;
  HighLatitudeRule highLatitudeRule = HighLatitudeRule.angleBased;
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
    ].join('|');

    if (_settingsSignature == signature) {
      return;
    }

    _settingsSignature = signature;
    locationController.text = settings.locationLabel ?? '';
    latitudeController.text = settings.latitude?.toStringAsFixed(6) ?? '';
    longitudeController.text = settings.longitude?.toStringAsFixed(6) ?? '';
    method = settings.calculationMethod;
    madhab = settings.madhab;
    highLatitudeRule = settings.highLatitudeRule;
  }

  void setMethod(PrayerCalculationMethod value) {
    method = value;
    notifyListeners();
  }

  void setMadhab(PrayerMadhab value) {
    madhab = value;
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
    locationController.text = locationName;
    latitudeController.text = latitude.toStringAsFixed(6);
    longitudeController.text = longitude.toStringAsFixed(6);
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
      latitude: double.parse(latitudeController.text.trim()),
      longitude: double.parse(longitudeController.text.trim()),
      locationLabel: locationController.text.trim(),
      calculationMethod: method,
      madhab: madhab,
      highLatitudeRule: highLatitudeRule,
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
    locationController.dispose();
    latitudeController.dispose();
    longitudeController.dispose();
    super.dispose();
  }
}
