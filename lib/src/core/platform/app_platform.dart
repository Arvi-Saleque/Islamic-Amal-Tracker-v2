import 'package:flutter/foundation.dart';

/// True where the Android-native side exists: home-screen widgets, native
/// alarms and full-screen reminders, app locks, screen time and the device
/// settings pages that go with them. iOS hides these until it has its own
/// (see docs/notes/ios_port_plan.md).
bool get hasAndroidNativeFeatures =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
