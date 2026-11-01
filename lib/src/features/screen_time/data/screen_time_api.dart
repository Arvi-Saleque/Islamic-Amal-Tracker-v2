import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/screen_time_rules.dart';

/// The phone's usage numbers (Android only). The details never leave the
/// phone: no database table, no sync.
abstract interface class ScreenTimeApi {
  Future<bool> hasUsageAccess();

  /// Opens Android's "Usage access" settings.
  Future<void> openUsageAccessSettings();

  /// The usage of [start]..[end] and of each window, or null without
  /// access or on another platform.
  Future<ScreenTimeRaw?> queryUsage({
    required DateTime start,
    required DateTime end,
    required List<ScreenWindow> windows,
  });
}

class MethodChannelScreenTimeApi implements ScreenTimeApi {
  const MethodChannelScreenTimeApi();

  static const _channel = MethodChannel('com.amaltracker.app/screen_time');

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> hasUsageAccess() async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> openUsageAccessSettings() async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>('openUsageAccessSettings');
    } catch (_) {}
  }

  @override
  Future<ScreenTimeRaw?> queryUsage({
    required DateTime start,
    required DateTime end,
    required List<ScreenWindow> windows,
  }) async {
    if (!_android) return null;
    try {
      final result = await _channel.invokeMethod<Object?>('queryUsage', {
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
        'windows': [
          for (final w in windows)
            [w.start.millisecondsSinceEpoch, w.end.millisecondsSinceEpoch],
        ],
      });
      return ScreenTimeRaw.fromJson(result);
    } catch (error) {
      debugPrint('Screen time query failed: $error');
      return null;
    }
  }
}

const _overridesKey = 'screen_time_app_kinds';
const _cardHiddenKey = 'screen_time_card_hidden';

/// The user's own app kinds (package → kind), on this phone only.
Future<Map<String, AppKind>> readAppKindOverrides() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_overridesKey);
    if (raw == null) return const {};
    final json = jsonDecode(raw);
    if (json is! Map) return const {};
    return {
      for (final entry in json.entries)
        if (entry.key is String)
          if (AppKind.fromValue(entry.value) case final AppKind kind)
            entry.key as String: kind,
    };
  } catch (_) {
    return const {};
  }
}

Future<void> writeAppKindOverrides(Map<String, AppKind> overrides) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _overridesKey,
      jsonEncode({for (final e in overrides.entries) e.key: e.value.value}),
    );
  } catch (_) {}
}

Future<bool> readScreenTimeCardHidden() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_cardHiddenKey) ?? false;
  } catch (_) {
    return false;
  }
}

Future<void> writeScreenTimeCardHidden(bool hidden) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_cardHiddenKey, hidden);
  } catch (_) {}
}
