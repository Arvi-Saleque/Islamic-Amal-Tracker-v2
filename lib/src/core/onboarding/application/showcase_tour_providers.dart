import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/local_showcase_tour_storage.dart';
import '../data/showcase_tour_storage.dart';
import '../domain/showcase_tour_id.dart';
import 'showcase_tour_controller.dart';

/// Provider for checking if auto-start is enabled.
/// Tests can override this to false. Production defaults to true.
final showcaseAutoStartEnabledProvider = Provider<bool>((ref) => true);

/// Provider for SharedPreferences. MUST be overridden in main.dart before app run.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final showcaseTourStorageProvider = Provider<ShowcaseTourStorage>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalShowcaseTourStorage(prefs);
});

/// Provider for a pending showcase tour replay request.
class PendingShowcaseReplayNotifier extends Notifier<ShowcaseTourId?> {
  @override
  ShowcaseTourId? build() => null;

  void queueReplay(ShowcaseTourId? id) {
    state = id;
  }
}

final pendingShowcaseReplayProvider =
    NotifierProvider<PendingShowcaseReplayNotifier, ShowcaseTourId?>(
      PendingShowcaseReplayNotifier.new,
    );

final showcaseTourControllerProvider = Provider<ShowcaseTourController>((ref) {
  final storage = ref.watch(showcaseTourStorageProvider);
  final enableAutoStart = ref.watch(showcaseAutoStartEnabledProvider);
  return ShowcaseTourController(
    storage: storage,
    enableAutoStart: enableAutoStart,
  );
});
