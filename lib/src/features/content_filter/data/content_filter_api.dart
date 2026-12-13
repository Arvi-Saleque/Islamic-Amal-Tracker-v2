import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/content_filter_settings.dart';

/// Where the content filter stands on this phone.
@immutable
class ContentFilterStatus {
  const ContentFilterStatus({
    this.dnsOn = false,
    this.vpnPrepared = false,
    this.vpnRunning = false,
    this.revokedAt,
    this.selfTestFailed = false,
    this.otherVpn = false,
    this.accessibility = false,
    this.privateDnsMode,
    this.privateDnsHost,
    this.blockedToday = 0,
    this.shortsMinutesToday = 0,
  });

  factory ContentFilterStatus.fromMap(Map<Object?, Object?>? map) {
    int asInt(Object? v) => v is num ? v.toInt() : 0;
    final revoked = asInt(map?['revokedAt']);
    return ContentFilterStatus(
      dnsOn: map?['dnsOn'] == true,
      vpnPrepared: map?['vpnPrepared'] == true,
      vpnRunning: map?['vpnRunning'] == true,
      revokedAt: revoked > 0
          ? DateTime.fromMillisecondsSinceEpoch(revoked)
          : null,
      selfTestFailed: asInt(map?['selfTestFailedAt']) > 0,
      otherVpn: map?['otherVpn'] == true,
      accessibility: map?['accessibility'] == true,
      privateDnsMode: map?['privateDnsMode'] as String?,
      privateDnsHost: map?['privateDnsHost'] as String?,
      blockedToday: asInt(map?['blockedToday']),
      shortsMinutesToday: asInt(map?['shortsMinutesToday']),
    );
  }

  /// The plan on the phone wants the DNS filter.
  final bool dnsOn;

  /// The user agreed to the VPN in Android's dialog.
  final bool vpnPrepared;

  /// The filter runs right now.
  final bool vpnRunning;

  /// Android took the VPN away (another VPN, or Settings) at this time.
  final DateTime? revokedAt;

  /// The start check found no working internet through the filter, so
  /// the filter stopped itself; only a retry starts it again.
  final bool selfTestFailed;

  /// Another VPN is running.
  final bool otherVpn;

  /// The accessibility service (shared with strict alarm) is on.
  final bool accessibility;
  final String? privateDnsMode;
  final String? privateDnsHost;
  final int blockedToday;
  final int shortsMinutesToday;

  PrivateDnsKind get privateDns =>
      privateDnsKind(privateDnsMode, privateDnsHost);

  /// The DNS filter is wanted but not running.
  bool get dnsStopped => dnsOn && !vpnRunning;
}

/// The native side (Android only); every call is safe elsewhere.
abstract interface class ContentFilterApi {
  Future<ContentFilterStatus> status();
  Future<ContentFilterStatus> setConfig(String config);

  /// Android's VPN dialog; true once the user allowed it.
  Future<bool> prepareVpn();

  /// Starts the filter again after a failed start check.
  Future<ContentFilterStatus> retry();
  Future<void> clear();
  Future<void> openPrivateDnsSettings();
  Future<void> openVpnSettings();
  Future<void> openAccessibilitySettings();
}

class MethodChannelContentFilterApi implements ContentFilterApi {
  const MethodChannelContentFilterApi();

  static const _channel = MethodChannel('iam/content_filter');

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<ContentFilterStatus> _status(String method, [Object? args]) async {
    if (!_android) return const ContentFilterStatus();
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>(
        method,
        args,
      );
      return ContentFilterStatus.fromMap(map);
    } catch (error) {
      debugPrint('Content filter $method failed: $error');
      return const ContentFilterStatus();
    }
  }

  Future<bool> _call(String method) async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } catch (error) {
      debugPrint('Content filter $method failed: $error');
      return false;
    }
  }

  @override
  Future<ContentFilterStatus> status() => _status('getStatus');

  @override
  Future<ContentFilterStatus> setConfig(String config) =>
      _status('setConfig', {'config': config});

  @override
  Future<bool> prepareVpn() => _call('prepareVpn');

  @override
  Future<ContentFilterStatus> retry() => _status('retry');

  @override
  Future<void> clear() => _call('clear');

  @override
  Future<void> openPrivateDnsSettings() => _call('openPrivateDnsSettings');

  @override
  Future<void> openVpnSettings() => _call('openVpnSettings');

  @override
  Future<void> openAccessibilitySettings() =>
      _call('openAccessibilitySettings');
}
