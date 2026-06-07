import '../domain/showcase_tour_id.dart';

/// Interface for storing the completion status of showcase tours.
abstract class ShowcaseTourStorage {
  /// Checks if the tour with the given [id] has been completed.
  Future<bool> isTourCompleted(ShowcaseTourId id);

  /// Marks the tour with the given [id] as completed.
  Future<void> markTourCompleted(ShowcaseTourId id);

  /// Resets the completion status of the tour with the given [id].
  Future<void> resetTour(ShowcaseTourId id);

  /// Resets the completion status of all tours.
  Future<void> resetAllTours();

  /// Gets the currently stored onboarding content version.
  Future<int?> getStoredOnboardingVersion();

  /// Sets the currently stored onboarding content version.
  Future<void> setStoredOnboardingVersion(int version);

  /// Checks if the tours should be reset based on a version mismatch.
  Future<bool> shouldResetForVersion(int currentVersion);

  /// Resets all completed tours and updates the stored version to the new one.
  Future<void> markAllIncompleteForNewVersion(int currentVersion);
}
