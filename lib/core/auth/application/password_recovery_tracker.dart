import 'dart:async';

import 'package:flutter/foundation.dart';

/// Remembers that a password-reset link opened the app, until the router
/// shows the new-password screen.
///
/// Supabase reports a reset link as a `passwordRecovery` auth event. When
/// the link starts the app from closed, that event can come before the
/// router exists, and a later event (a token refresh) can replace it, so a
/// listener the router adds can miss it. This tracker listens from the moment
/// Supabase starts and keeps the flag until the router takes it.
class PasswordRecoveryTracker {
  PasswordRecoveryTracker();

  /// The app-wide tracker, attached in `main`.
  static final instance = PasswordRecoveryTracker();

  final ValueNotifier<bool> _pending = ValueNotifier<bool>(false);
  StreamSubscription<bool>? _subscription;

  /// True while a reset link waits for the new-password screen.
  ValueListenable<bool> get pending => _pending;

  /// Starts listening. [isRecovery] gives true for each password-recovery
  /// auth event. Only the first call attaches.
  void attach(Stream<bool> isRecovery) {
    _subscription ??= isRecovery.listen((recovery) {
      if (recovery) _pending.value = true;
    }, onError: (Object _) {});
  }

  /// Returns true once per reset link and clears the flag.
  bool take() {
    if (!_pending.value) return false;
    _pending.value = false;
    return true;
  }

  @visibleForTesting
  Future<void> detach() async {
    await _subscription?.cancel();
    _subscription = null;
    _pending.value = false;
  }
}
