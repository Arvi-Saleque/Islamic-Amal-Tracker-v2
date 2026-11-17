import 'dart:async';
import 'dart:io';

import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../onboarding/application/showcase_tour_providers.dart';

// Meta app events for install-ad measurement (2026-11-17).
//
// What Meta gets: the SDK's own install / app-open events (automatic, with
// the Android advertising ID) and one custom event, `first_prayer_logged`,
// once per install, without parameters. Nothing about prayers, dhikr,
// names, emails or accounts is ever sent. Android only: on iOS the SDK is
// not started (Info.plist turns auto-init off) and nothing is called.

/// The one custom event.
const firstPrayerLoggedEvent = 'first_prayer_logged';

/// Where events go; faked in tests.
abstract class AdEventsSink {
  Future<void> logEvent(String name);
}

/// The Meta SDK. Every call is guarded: the SDK can never crash the app or
/// hold up the UI, offline included.
class MetaAdEventsSink implements AdEventsSink {
  MetaAdEventsSink([FacebookAppEvents? sdk]) : _sdk = sdk;

  FacebookAppEvents? _sdk;

  static bool get _supported => !kIsWeb && Platform.isAndroid;

  FacebookAppEvents get _events => _sdk ??= FacebookAppEvents();

  @override
  Future<void> logEvent(String name) async {
    if (!_supported) return;
    try {
      await _events.logEvent(name: name);
    } catch (error) {
      debugPrint('Meta event $name not sent: $error');
    }
  }

  /// Debug builds only: the SDK's logs in logcat.
  Future<void> enableDebugLogging() async {
    if (!_supported || !kDebugMode) return;
    try {
      await _events.setDebugLoggingEnabled(true);
    } catch (error) {
      debugPrint('Meta debug logging not enabled: $error');
    }
  }
}

/// `first_prayer_logged`: once per install, the first time a prayer (fard,
/// Jumu'ah, sunnah or witr) is marked prayed or kaza. People who already had
/// marks when this version first ran never send it (decision 2026-11-17):
/// the event is for new installs from the ads.
class FirstPrayerEvent {
  FirstPrayerEvent(this._prefs, this._sink);

  final SharedPreferences _prefs;
  final AdEventsSink _sink;

  /// Sent (or not to be sent) on this install.
  static const doneKey = 'meta.first_prayer_logged';

  /// The check for marks made before this version ran.
  static const baselineKey = 'meta.first_prayer_baseline_checked';

  bool get _done => _prefs.getBool(doneKey) ?? false;

  /// Once, at app start: an install that already has marks never sends it.
  Future<void> checkBaseline(Future<bool> Function() hasPrayedMarks) async {
    if (_prefs.getBool(baselineKey) ?? false) return;
    try {
      if (!_done && await hasPrayedMarks()) {
        await _prefs.setBool(doneKey, true);
      }
      await _prefs.setBool(baselineKey, true);
    } catch (_) {
      // Tried again on the next start.
    }
  }

  /// A prayer was just marked prayed or kaza.
  Future<void> onPrayerMarked() async {
    if (_done) return;
    // The start-up check has not run (a mark within the first moment of
    // this version): treat it as an older install, never send.
    final checked = _prefs.getBool(baselineKey) ?? false;
    await _prefs.setBool(doneKey, true);
    if (!checked) {
      await _prefs.setBool(baselineKey, true);
      return;
    }
    await _sink.logEvent(firstPrayerLoggedEvent);
  }
}

final adEventsSinkProvider = Provider<AdEventsSink>(
  (ref) => MetaAdEventsSink(),
);

final firstPrayerEventProvider = Provider<FirstPrayerEvent>((ref) {
  return FirstPrayerEvent(
    ref.watch(sharedPreferencesProvider),
    ref.watch(adEventsSinkProvider),
  );
});
