import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/local_showcase_tour_storage.dart';
import '../data/showcase_tour_storage.dart';
import 'showcase_tour_controller.dart';

/// Provider for checking if auto-start is enabled. 
/// Tests can override this to false. Production defaults to true.
final showcaseAutoStartEnabledProvider = Provider<bool>((ref) => true);

/// Provider for SharedPreferences. MUST be overridden in main.dart before app run.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

/// Provider for the ShowcaseTourStorage implementation.
final showcaseTourStorageProvider = Provider<ShowcaseTourStorage>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalShowcaseTourStorage(prefs);
});

final showcaseTourControllerProvider = Provider<ShowcaseTourController>((ref) {
  final storage = ref.watch(showcaseTourStorageProvider);
  final enableAutoStart = ref.watch(showcaseAutoStartEnabledProvider);
  return ShowcaseTourController(
    storage: storage,
    enableAutoStart: enableAutoStart,
  );
});
