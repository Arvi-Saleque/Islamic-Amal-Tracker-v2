import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers that a password-reset link opened the app, until the user has
/// set a new password.
///
/// Supabase reports a reset link as a `passwordRecovery` auth event. When
/// the link starts the app from closed, that event can come before the
/// router exists, and a later event (a token refresh) can replace it, so a
/// listener the router adds can miss it. This tracker listens from the moment
/// Supabase starts.
///
/// A reset link also signs the user in. Without a lock, leaving the
/// new-password screen (back, or closing and reopening the app) gave full
/// access to the account without a new password. [required] stays true, and
/// is kept across restarts, until the new password is saved ([complete]) or
/// the user signs out; the router keeps the user on the new-password screen
/// while it is true.
class PasswordRecoveryTracker {
  PasswordRecoveryTracker();

  /// The app-wide tracker, attached in `main`.
  static final instance = PasswordRecoveryTracker();

  /// SharedPreferences key that keeps [required] across restarts.
  static const prefsKey = 'password_recovery_required';

  final ValueNotifier<bool> _pending = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _required = ValueNotifier<bool>(false);
  StreamSubscription<bool>? _subscription;
  StreamSubscription<void>? _signedOutSubscription;
  SharedPreferences? _prefs;

  /// True while a reset link waits for the new-password screen.
  ValueListenable<bool> get pending => _pending;

  /// True from a reset link until a new password is saved or the user signs
  /// out. The app shows only the new-password screen while it is true.
  ValueListenable<bool> get required => _required;

  /// Starts listening. [isRecovery] gives true for each password-recovery
  /// auth event; [signedOut] fires when the user signs out. Only the first
  /// call attaches.
  void attach(Stream<bool> isRecovery, {Stream<void>? signedOut}) {
    if (_subscription != null) return;
    _subscription = isRecovery.listen((recovery) {
      if (!recovery) return;
      _pending.value = true;
      _setRequired(true);
    }, onError: (Object _) {});
    _signedOutSubscription = signedOut?.listen(
      (_) => _setRequired(false),
      onError: (Object _) {},
    );
  }

  /// Keeps [required] in [prefs], and restores it from an earlier run.
  void useStorage(SharedPreferences prefs) {
    _prefs = prefs;
    if (_required.value) {
      unawaited(prefs.setBool(prefsKey, true));
    } else if (prefs.getBool(prefsKey) ?? false) {
      _required.value = true;
    }
  }

  /// Returns true once per reset link and clears the flag.
  bool take() {
    if (!_pending.value) return false;
    _pending.value = false;
    return true;
  }

  /// The new password was saved: the app opens again.
  void complete() {
    _pending.value = false;
    _setRequired(false);
  }

  void _setRequired(bool value) {
    _required.value = value;
    final prefs = _prefs;
    if (prefs == null) return;
    if (value) {
      unawaited(prefs.setBool(prefsKey, true));
    } else {
      unawaited(prefs.remove(prefsKey));
    }
  }

  @visibleForTesting
  Future<void> detach() async {
    await _subscription?.cancel();
    await _signedOutSubscription?.cancel();
    _subscription = null;
    _signedOutSubscription = null;
    _prefs = null;
    _pending.value = false;
    _required.value = false;
  }
}

/// Where the router sends [location] while a password reset waits for a new
/// password: everything but the new-password screen goes there.
String? passwordRecoveryRedirect({
  required bool recoveryRequired,
  required String location,
  required String updatePasswordPath,
}) {
  if (!recoveryRequired || location == updatePasswordPath) return null;
  return updatePasswordPath;
}
