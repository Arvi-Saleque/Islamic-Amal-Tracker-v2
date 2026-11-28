import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../onboarding/application/showcase_tour_providers.dart';
import 'usage_time_tracker.dart';

/// The app's one [UsageTimeTracker]. Null where there is no storage (some
/// tests): time is then simply not kept.
final usageTimeTrackerProvider = Provider<UsageTimeTracker?>((ref) {
  try {
    return UsageTimeTracker(
      prefs: ref.read(sharedPreferencesProvider),
      now: DateTime.now,
    );
  } catch (_) {
    return null;
  }
});
