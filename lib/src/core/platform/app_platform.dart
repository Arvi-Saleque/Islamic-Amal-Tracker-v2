import 'package:flutter/foundation.dart';

/// True where the Android-native side exists: home-screen widgets, native
/// alarms and full-screen reminders, app locks, screen time and the device
/// settings pages that go with them. iOS hides these until it has its own
/// (see docs/notes/ios_port_plan.md).
bool get hasAndroidNativeFeatures =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// The browser build (Flutter web). It is the same app, but the owner left
/// out what only a phone does (2026-12-26): reminders and alarms, the app
/// locks and screen time, home screen widgets, and the phone settings pages
/// that serve them. Those screens and buttons are hidden there.
bool get isWebApp => kIsWeb;

/// Reminders, alarms and the notifications that go with them (Durood and
/// Istighfar, routine nudges, the weekly review): everywhere but the
/// browser build.
bool get hasDeviceReminders => !kIsWeb;
