import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../quran/domain/quran_models.dart';
import 'quran_lock_snapshot.dart';

/// What Android says about the lock-screen paths on this phone (J0).
class QuranLockStatus {
  const QuranLockStatus({
    required this.sdk,
    required this.manufacturer,
    required this.notificationsEnabled,
    required this.channelEnabled,
    required this.canUseFullScreenIntent,
    required this.keyguardSecure,
    required this.keyguardLocked,
    required this.lockScreenNotifications,
    required this.lockScreenPrivate,
    required this.exactAlarms,
    required this.engineAttached,
    required this.hasSnapshot,
  });

  factory QuranLockStatus.fromMap(Map<Object?, Object?> map) {
    bool b(String k) => map[k] == true;
    return QuranLockStatus(
      sdk: map['sdk'] is int ? map['sdk'] as int : 0,
      manufacturer: '${map['manufacturer'] ?? ''}',
      notificationsEnabled: b('notificationsEnabled'),
      channelEnabled: b('channelEnabled'),
      canUseFullScreenIntent: b('canUseFullScreenIntent'),
      keyguardSecure: b('keyguardSecure'),
      keyguardLocked: b('keyguardLocked'),
      lockScreenNotifications: map['lockScreenNotifications'] is int
          ? map['lockScreenNotifications'] as int
          : -1,
      lockScreenPrivate: map['lockScreenPrivate'] is int
          ? map['lockScreenPrivate'] as int
          : -1,
      exactAlarms: b('exactAlarms'),
      engineAttached: b('engineAttached'),
      hasSnapshot: b('hasSnapshot'),
    );
  }

  final int sdk;
  final String manufacturer;
  final bool notificationsEnabled;

  /// The journey notification channel is not turned off.
  final bool channelEnabled;
  final bool canUseFullScreenIntent;

  /// The phone has a PIN, pattern, password or biometrics.
  final bool keyguardSecure;
  final bool keyguardLocked;

  /// Settings.Secure lock_screen_show_notifications: 1 on, 0 off, -1 unknown.
  final int lockScreenNotifications;

  /// lock_screen_allow_private_notifications: 1 show all, 0 hide sensitive,
  /// -1 unknown.
  final int lockScreenPrivate;
  final bool exactAlarms;
  final bool engineAttached;
  final bool hasSnapshot;
}

/// Which lock-screen reader to open (J0 compares the two).
enum QuranLockVariant { native, flutter }

/// The channel to Android's lock-screen reader and journey notification
/// (Kotlin `QuranLock.kt`). Android only; every call is a no-op elsewhere.
class QuranLockBridge {
  QuranLockBridge({MethodChannel? channel, bool? isAndroid})
    : _channel = channel ?? const MethodChannel(quranLockChannelName),
      _android = isAndroid ?? defaultTargetPlatform == TargetPlatform.android;

  static const quranLockChannelName = 'iam/quran_lock';

  final MethodChannel _channel;
  final bool _android;

  bool get available => _android;

  Future<T?> _call<T>(String method, [Object? args]) async {
    if (!_android) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('quran lock $method failed: ${e.code} ${e.message}');
      return null;
    }
  }

  /// Hands Android today's snapshot (replaces the old one).
  Future<bool> setSnapshot(QuranLockSnapshot snapshot) async =>
      await _call<bool>('setSnapshot', {'json': snapshot.encode()}) ?? false;

  /// Forgets the snapshot and what the reader recorded (sign-out, a journey
  /// removed).
  Future<void> clear() => _call<void>('clear');

  Future<bool> openReader(QuranLockVariant variant) async =>
      await _call<bool>('openReader', {'variant': variant.name}) ?? false;

  /// The journey notification, now or after [delay] (to test with the
  /// phone locked). [fullScreen]: also as a full-screen intent, only where
  /// Android allows it.
  Future<bool> postNotification({
    Duration delay = Duration.zero,
    bool fullScreen = false,
  }) async =>
      await _call<bool>('postNotification', {
        'delayMillis': delay.inMilliseconds,
        'fullScreen': fullScreen,
      }) ??
      false;

  Future<void> cancelNotification() => _call<void>('cancelNotification');

  Future<QuranLockStatus?> status() async {
    final map = await _call<Map<Object?, Object?>>('status');
    return map == null ? null : QuranLockStatus.fromMap(map);
  }

  /// What the reader and the notification recorded since the last call;
  /// Android forgets them once read.
  Future<List<QuranLockEvent>> drainEvents() async {
    final raw = await _call<String>('drainEvents');
    return raw == null ? const [] : QuranLockEvent.parseLines(raw);
  }

  Future<void> openFullScreenSettings() =>
      _call<void>('openFullScreenSettings');

  Future<void> openNotificationSettings() =>
      _call<void>('openNotificationSettings');

  /// Starts answering Android's "listen" (from the lock-screen reader or the
  /// notification). Returns a listen request Android kept while the app was
  /// not running (the press that started it), if any.
  ///
  /// [onOpen]: "open in the app" at an ayah. [onToggle]: pause or play the
  /// recitation the lock screen started.
  Future<({QuranRef ref, QuranRef? end, bool bangla})?> attach(
    Future<void> Function(QuranRef from, QuranRef? end, bool bangla) onListen, {
    void Function(QuranRef ref)? onOpen,
    Future<void> Function()? onToggle,
  }) async {
    if (!_android) return null;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'listen':
          final ref = _ref(call.arguments);
          if (ref != null) {
            await onListen(ref, _end(call.arguments), _bangla(call.arguments));
          }
          return true;
        case 'open':
          final ref = _ref(call.arguments);
          if (ref != null) onOpen?.call(ref);
          return true;
        case 'audioToggle':
          await onToggle?.call();
          return true;
      }
      return null;
    });
    final pending = await _call<Map<Object?, Object?>>('attach');
    final ref = _ref(pending);
    if (ref == null) return null;
    return (ref: ref, end: _end(pending), bangla: _bangla(pending));
  }

  /// "Open in the app" pressed while the app was not running, if any (kept
  /// for two minutes).
  Future<QuranRef?> takePendingOpen() async =>
      _ref(await _call<Map<Object?, Object?>>('takePendingOpen'));

  /// Tells the lock-screen reader what the shared player does with the
  /// recitation it started: [active] (still ours), [playing], the ayah.
  Future<void> reportAudio({
    required bool active,
    required bool playing,
    QuranRef? ref,
  }) => _call<void>('audioState', {
    'active': active,
    'playing': playing,
    's': ?ref?.surah,
    'a': ?ref?.ayah,
  });

  static bool _bangla(Object? args) => args is Map && args['bn'] != false;

  static QuranRef? _ref(Object? args) {
    if (args is! Map) return null;
    final s = args['s'];
    final a = args['a'];
    return s is int && a is int ? QuranRef(s, a) : null;
  }

  static QuranRef? _end(Object? args) {
    if (args is! Map) return null;
    final s = args['es'];
    final a = args['ea'];
    return s is int && a is int ? QuranRef(s, a) : null;
  }
}
