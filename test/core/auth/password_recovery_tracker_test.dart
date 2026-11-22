import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/password_recovery_tracker.dart';

void main() {
  late PasswordRecoveryTracker tracker;
  late StreamController<bool> events;

  setUp(() {
    tracker = PasswordRecoveryTracker();
    events = StreamController<bool>();
    tracker.attach(events.stream);
  });

  tearDown(() async {
    await tracker.detach();
    await events.close();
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
}
