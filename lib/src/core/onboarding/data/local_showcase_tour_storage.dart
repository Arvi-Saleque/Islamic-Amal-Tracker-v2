import 'package:shared_preferences/shared_preferences.dart';

import '../domain/showcase_tour_id.dart';
import 'showcase_tour_storage.dart';

const _versionKey = 'showcase_tour_onboarding_version';

/// SharedPreferences-backed implementation of [ShowcaseTourStorage].
class LocalShowcaseTourStorage implements ShowcaseTourStorage {
  LocalShowcaseTourStorage(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<bool> isTourCompleted(ShowcaseTourId id) async {
    return _prefs.getBool(id.storageKey) ?? false;
  }

  @override
  Future<void> markTourCompleted(ShowcaseTourId id) async {
    await _prefs.setBool(id.storageKey, true);
  }

  @override
  Future<void> resetTour(ShowcaseTourId id) async {
    await _prefs.remove(id.storageKey);
  }

  @override
  Future<void> resetAllTours() async {
    for (final id in ShowcaseTourId.values) {
      await _prefs.remove(id.storageKey);
    }
  }

  @override
  Future<int?> getStoredOnboardingVersion() async {
    return _prefs.getInt(_versionKey);
  }

  @override
  Future<void> setStoredOnboardingVersion(int version) async {
    await _prefs.setInt(_versionKey, version);
  }

  @override
  Future<bool> shouldResetForVersion(int currentVersion) async {
    final storedVersion = await getStoredOnboardingVersion();
    // If there is no stored version, we don't reset because it's a new install
    // or an existing user getting tours for the first time. The caller should
    // just set the version to current. We only reset if stored < current.
    if (storedVersion == null) {
      return false;
    }
    return storedVersion < currentVersion;
  }

  @override
  Future<void> markAllIncompleteForNewVersion(int currentVersion) async {
    await resetAllTours();
    await setStoredOnboardingVersion(currentVersion);
  }
}
