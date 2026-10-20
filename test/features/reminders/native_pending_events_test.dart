import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/native_pending_events.dart';

/// Native events used to be joined with ';', which a dhikr mission text can
/// contain. New builds use one event per line; old strings still parse.
void main() {
  String event(String ruleId, {String dhikr = 'SubhanAllah'}) => jsonEncode({
    'ruleId': ruleId,
    'action': 'FIRED',
    'payload': jsonEncode({'missionDhikrText': dhikr}),
  });

  test('one event per line', () {
    final a = event('a');
    final b = event('b');
    expect(splitNativePendingEvents('$a\n$b'), [a, b]);
  });

  test('a ; inside the text does not split a newline-joined event', () {
    final a = event('a', dhikr: 'SubhanAllah; Alhamdulillah');
    final b = event('b');
    expect(splitNativePendingEvents('$a\n$b'), [a, b]);
  });

  test('legacy ;-joined events keep a ; inside the text', () {
    final a = event('a', dhikr: 'SubhanAllah; Alhamdulillah;');
    final b = event('b');
    final c = event('c');
    expect(splitNativePendingEvents('$a;$b;$c'), [a, b, c]);
  });

  test('legacy ;-joined events followed by new lines', () {
    final a = event('a');
    final b = event('b');
    final c = event('c', dhikr: 'x;y');
    expect(splitNativePendingEvents('$a;$b\n$c'), [a, b, c]);
  });

  test('old ruleId:ACTION:millis entries', () {
    expect(splitNativePendingEvents('r1:DISMISS:10;r2:SNOOZE:20'), [
      'r1:DISMISS:10',
      'r2:SNOOZE:20',
    ]);
  });

  test('empty input gives nothing', () {
    expect(splitNativePendingEvents(''), isEmpty);
    expect(splitNativePendingEvents('\n;\n'), isEmpty);
  });
}
