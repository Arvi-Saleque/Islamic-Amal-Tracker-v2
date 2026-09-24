import 'package:flutter_riverpod/flutter_riverpod.dart';

final syncAccountGenerationProvider = Provider<SyncAccountGenerationGuard>(
  (ref) => SyncAccountGenerationGuard(),
);

final class SyncAccountSnapshot {
  const SyncAccountSnapshot({required this.userId, required this.generation});

  final String userId;
  final int generation;
}

/// Invalidates asynchronous sync work as soon as the authenticated account
/// changes, even when an older network response arrives later.
final class SyncAccountGenerationGuard {
  String? _activeUserId;
  int _generation = 0;

  SyncAccountSnapshot activateUser(String userId) {
    if (_activeUserId != userId) {
      _generation++;
      _activeUserId = userId;
    }
    return SyncAccountSnapshot(userId: userId, generation: _generation);
  }

  SyncAccountSnapshot capture(String userId) {
    if (_activeUserId == null) return activateUser(userId);
    return SyncAccountSnapshot(userId: userId, generation: _generation);
  }

  void invalidate() {
    _generation++;
    _activeUserId = null;
  }

  bool isCurrent(SyncAccountSnapshot snapshot) {
    return _activeUserId == snapshot.userId &&
        _generation == snapshot.generation;
  }
}
