import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The release the "what's new" popup describes. Change it, together with
/// the popup's content (`whats_new_dialog.dart`), when a release brings
/// something worth telling: every phone then shows the popup once more,
/// after an update and after a fresh install alike. A build that only fixes
/// things keeps it as it is, so nobody is asked twice.
const whatsNewRelease = '2.3.21';

/// Phone-only (SharedPreferences, never synced): the release whose popup
/// this phone has already shown.
const whatsNewSeenKey = 'whats_new.seen_release';

/// Whether this phone has not shown the popup of [whatsNewRelease] yet.
/// False when the store can't be read, so the popup never blocks start-up.
Future<bool> whatsNewDue() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(whatsNewSeenKey) != whatsNewRelease;
  } catch (_) {
    return false;
  }
}

/// Records that the popup of [whatsNewRelease] was shown on this phone.
Future<void> markWhatsNewSeen() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(whatsNewSeenKey, whatsNewRelease);
  } catch (_) {
    // Shown again next start: harmless.
  }
}

/// Keeps other start-up popups (the nickname question) back while the
/// "what's new" popup is due or open, so two never stack.
abstract final class WhatsNewGate {
  static final ValueNotifier<int> _holds = ValueNotifier<int>(0);

  static bool get busy => _holds.value > 0;

  static void hold() => _holds.value++;

  static void release() {
    if (_holds.value > 0) _holds.value--;
  }

  /// Completes once nothing holds the gate.
  static Future<void> idle() {
    if (!busy) return Future<void>.value();
    final done = Completer<void>();
    void listener() {
      if (busy || done.isCompleted) return;
      _holds.removeListener(listener);
      done.complete();
    }

    _holds.addListener(listener);
    return done.future;
  }

  @visibleForTesting
  static void reset() => _holds.value = 0;
}
