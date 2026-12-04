import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Set when a home widget's "Set location" was tapped (no location yet):
/// the prayer page's location card opens the location setup once.
class PendingLocationSetupNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final pendingLocationSetupProvider =
    NotifierProvider<PendingLocationSetupNotifier, bool>(
      PendingLocationSetupNotifier.new,
    );
