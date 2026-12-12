import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Where strict alarm protection stands on this phone.
@immutable
class AlarmGuardStatus {
  const AlarmGuardStatus({
    this.enabled = false,
    this.accessibility = false,
    this.deviceAdmin = false,
    this.active = false,
  });

  factory AlarmGuardStatus.fromMap(Map<Object?, Object?>? map) =>
      AlarmGuardStatus(
        enabled: map?['enabled'] == true,
        accessibility: map?['accessibility'] == true,
        deviceAdmin: map?['deviceAdmin'] == true,
        active: map?['active'] == true,
      );

  /// The user's switch.
  final bool enabled;

  /// The accessibility service is on (power menu, settings pages, volume keys).
  final bool accessibility;

  /// Device admin is on (no uninstall while it is on).
  final bool deviceAdmin;

  /// A mission alarm is ringing right now and the guard is acting.
  final bool active;

  /// How many of the two permissions are still missing (0-2) while on.
  int get missing =>
      enabled ? (accessibility ? 0 : 1) + (deviceAdmin ? 0 : 1) : 0;
}

/// Strict alarm protection (Android only): while an alarm's mission is not
/// done, a reboot rings it again, the volume stays up, and (with the two
/// permissions) the power menu, uninstall and the app's settings pages are
/// closed. Shares the strong alarm channel.
abstract interface class AlarmGuardApi {
  Future<AlarmGuardStatus> status();
  Future<AlarmGuardStatus> setEnabled(bool enabled);
  Future<void> openAccessibilitySettings();
  Future<void> requestDeviceAdmin();
  Future<AlarmGuardStatus> removeDeviceAdmin();
}

class MethodChannelAlarmGuardApi implements AlarmGuardApi {
  const MethodChannelAlarmGuardApi();

  static const _channel = MethodChannel('iam/native_alarm');

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<AlarmGuardStatus> _status(String method, [Object? args]) async {
    if (!_android) return const AlarmGuardStatus();
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>(
        method,
        args,
      );
      return AlarmGuardStatus.fromMap(map);
    } catch (error) {
      debugPrint('Alarm guard $method failed: $error');
      return const AlarmGuardStatus();
    }
  }

  Future<void> _call(String method) async {
    if (!_android) return;
    try {
      await _channel.invokeMethod<bool>(method);
    } catch (error) {
      debugPrint('Alarm guard $method failed: $error');
    }
  }

  @override
  Future<AlarmGuardStatus> status() => _status('getAlarmGuardStatus');

  @override
  Future<AlarmGuardStatus> setEnabled(bool enabled) =>
      _status('setAlarmGuardEnabled', {'enabled': enabled});

  @override
  Future<void> openAccessibilitySettings() =>
      _call('openAlarmGuardAccessibilitySettings');

  @override
  Future<void> requestDeviceAdmin() => _call('requestAlarmGuardDeviceAdmin');

  @override
  Future<AlarmGuardStatus> removeDeviceAdmin() =>
      _status('removeAlarmGuardDeviceAdmin');
}
