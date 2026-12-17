import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/password_recovery_tracker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late PasswordRecoveryTracker tracker;
  late StreamController<bool> events;
  late StreamController<void> signedOut;

  setUp(() {
    tracker = PasswordRecoveryTracker();
    events = StreamController<bool>();
    signedOut = StreamController<void>();
    tracker.attach(events.stream, signedOut: signedOut.stream);
  });

  tearDown(() async {
    await tracker.detach();
    await events.close();
    await signedOut.close();
  });

  test('other auth events do not ask for the new-password screen', () async {
    events.add(false);
    await Future<void>.delayed(Duration.zero);

    expect(tracker.pending.value, isFalse);
    expect(tracker.take(), isFalse);
  });

  test('a reset link is kept until taken, then taken once', () async {
    var notified = 0;
    tracker.pending.addListener(() => notified++);

    events.add(true);
    // A later event, such as a token refresh, does not clear it.
    events.add(false);
    await Future<void>.delayed(Duration.zero);

    expect(tracker.pending.value, isTrue);
    expect(notified, 1);
    expect(tracker.take(), isTrue);
    expect(tracker.take(), isFalse);
    expect(tracker.pending.value, isFalse);
  });

  test('only the first attach listens', () async {
    final other = StreamController<bool>();
    tracker.attach(other.stream);

    other.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(tracker.pending.value, isFalse);

    events.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(tracker.pending.value, isTrue);

    unawaited(other.close());
  });

  test('a reset link locks the app until the new password is saved', () async {
    events.add(true);
    await Future<void>.delayed(Duration.zero);

    // Taking the navigation flag does not open the app.
    expect(tracker.take(), isTrue);
    expect(tracker.required.value, isTrue);

    tracker.complete();
    expect(tracker.required.value, isFalse);
  });

  test('signing out ends the lock', () async {
    events.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(tracker.required.value, isTrue);

    signedOut.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(tracker.required.value, isFalse);
  });

  test(
    'the lock is kept across a restart until the password is saved',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      // The reset link came before storage was ready.
      events.add(true);
      await Future<void>.delayed(Duration.zero);
      tracker.useStorage(prefs);
      expect(prefs.getBool(PasswordRecoveryTracker.prefsKey), isTrue);

      // The app is closed and opened again.
      final restarted = PasswordRecoveryTracker();
      restarted.useStorage(prefs);
      expect(restarted.required.value, isTrue);

      restarted.complete();
      await Future<void>.delayed(Duration.zero);
      expect(prefs.getBool(PasswordRecoveryTracker.prefsKey), isNull);
      await restarted.detach();
    },
  );

  group('passwordRecoveryRedirect', () {
    const path = '/auth/update-password';

    test('sends every page to the new-password screen while locked', () {
      for (final location in ['/', '/today', '/onboarding', '/auth/signin']) {
        expect(
          passwordRecoveryRedirect(
            recoveryRequired: true,
            location: location,
            updatePasswordPath: path,
          ),
          path,
        );
      }
      expect(
        passwordRecoveryRedirect(
          recoveryRequired: true,
          location: path,
          updatePasswordPath: path,
        ),
        isNull,
      );
    });

    test('does nothing without a reset link', () {
      expect(
        passwordRecoveryRedirect(
          recoveryRequired: false,
          location: '/today',
          updatePasswordPath: path,
        ),
        isNull,
      );
    });
  });
}
