import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screen_time/domain/screen_time_rules.dart';

/// The native side of the salah lock (Android only). Shares the screen
/// time channel.
abstract interface class SalahLockApi {
  Future<void> setConfig(String json);
  Future<void> endPrayer(String prayer, String day);
  Future<bool> canDrawOverlays();
  Future<void> openOverlaySettings();

  /// Apps a launcher shows, with Android's category.
  Future<List<AppUsage>> launchableApps();
}

class MethodChannelSalahLockApi implements SalahLockApi {
  const MethodChannelSalahLockApi();

  static const _channel = MethodChannel('com.amaltracker.app/screen_time');

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> setConfig(String json) async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('setStrictLockConfig', {
        'config': json,
      });
    } catch (error) {
      debugPrint('Salah lock config failed: $error');
    }
  }

  @override
  Future<void> endPrayer(String prayer, String day) async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('endStrictLockPrayer', {
        'prayer': prayer,
        'day': day,
      });
    } catch (_) {}
  }

  @override
  Future<bool> canDrawOverlays() async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<bool>('canDrawOverlays') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> openOverlaySettings() async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('openOverlaySettings');
    } catch (_) {}
  }

  @override
  Future<List<AppUsage>> launchableApps() async {
    if (!_android) return const [];
    try {
      final result = await _channel.invokeMethod<List<Object?>>(
        'listLaunchableApps',
      );
      return [for (final a in result ?? const []) ?AppUsage.fromJson(a)];
    } catch (_) {
      return const [];
    }
  }
}

const _addedKey = 'salah_lock_added';
const _removedKey = 'salah_lock_removed';

/// Apps the user added to / took out of the lock (this phone only).
Future<({Set<String> added, Set<String> removed})> readSalahLockApps() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return (
      added: (prefs.getStringList(_addedKey) ?? const []).toSet(),
      removed: (prefs.getStringList(_removedKey) ?? const []).toSet(),
    );
  } catch (_) {
    return (added: <String>{}, removed: <String>{});
  }
}

Future<void> writeSalahLockApps({
  required Set<String> added,
  required Set<String> removed,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_addedKey, added.toList()..sort());
    await prefs.setStringList(_removedKey, removed.toList()..sort());
  } catch (_) {}
}
