import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screen_time/domain/screen_time_rules.dart';

/// The native side of the salah and focus locks (Android only). Shares
/// the screen time channel.
abstract interface class SalahLockApi {
  /// Saves the plan of one lock ([kind]: `salah` or `focus`).
  Future<void> setConfig(String json, {String kind = 'salah'});
  Future<void> endPrayer(String prayer, String day);
  Future<bool> canDrawOverlays();
  Future<void> openOverlaySettings();

  /// Today's "open anyway" count per lock kind (phase 6a).
  Future<Map<String, int>> unlockCounts();

  /// The student's mentors' code seeds for the hard mode (phase 6c-2).
  Future<void> setMentorUnlockSeeds(List<String> seeds);

  /// Saves the daily limits ("{}" turns them off; phase 5c-2).
  Future<void> setDailyLimits(String json);

  /// "Do Not Disturb access" (phase 5c).
  Future<bool> hasDndAccess();
  Future<void> openDndSettings();

  /// Apps a launcher shows, with Android's category.
  Future<List<AppUsage>> launchableApps();

  /// An app's launcher icon as PNG bytes, or null when unknown.
  Future<Uint8List?> appIcon(String packageName);
}

class MethodChannelSalahLockApi implements SalahLockApi {
  const MethodChannelSalahLockApi();

  static const _channel = MethodChannel('com.amaltracker.app/screen_time');

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> setConfig(String json, {String kind = 'salah'}) async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('setStrictLockConfig', {
        'config': json,
        'kind': kind,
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
  Future<void> setMentorUnlockSeeds(List<String> seeds) async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('setMentorUnlockSeeds', {
        'seeds': seeds,
      });
    } catch (_) {}
  }

  @override
  Future<Map<String, int>> unlockCounts() async {
    if (!_android) return const {};
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'strictUnlockCounts',
      );
      return {
        for (final e in (result ?? const {}).entries)
          if (e.key is String && e.value is int)
            e.key as String: e.value as int,
      };
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<void> setDailyLimits(String json) async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('setDailyLimits', {'config': json});
    } catch (error) {
      debugPrint('Daily limits failed: $error');
    }
  }

  @override
  Future<bool> hasDndAccess() async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<bool>('hasDndAccess') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> openDndSettings() async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('openDndSettings');
    } catch (_) {}
  }

  @override
  Future<Uint8List?> appIcon(String packageName) async {
    if (!_android || packageName.isEmpty) return null;
    try {
      return await _channel.invokeMethod<Uint8List>('appIcon', {
        'package': packageName,
        'size': 96,
      });
    } catch (_) {
      return null;
    }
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

String _addedKey(String kind) => '${kind}_lock_added';
String _removedKey(String kind) => '${kind}_lock_removed';

/// Apps the user added to / took out of the [kind] lock (this phone only;
/// keys `salah_lock_added`, `focus_lock_removed`, …).
Future<({Set<String> added, Set<String> removed})> readLockApps(
  String kind,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return (
      added: (prefs.getStringList(_addedKey(kind)) ?? const []).toSet(),
      removed: (prefs.getStringList(_removedKey(kind)) ?? const []).toSet(),
    );
  } catch (_) {
    return (added: <String>{}, removed: <String>{});
  }
}

Future<void> writeLockApps(
  String kind, {
  required Set<String> added,
  required Set<String> removed,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_addedKey(kind), added.toList()..sort());
    await prefs.setStringList(_removedKey(kind), removed.toList()..sort());
  } catch (_) {}
}
