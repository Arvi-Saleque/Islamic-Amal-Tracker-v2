// Mentor unlock codes (phase 6c-2): a 6-digit code made from a link's
// seed and the 5-minute step of the clock (HMAC-SHA256, like an
// authenticator app). The mentor's app shows it; the student's phone checks
// it offline (Kotlin MentorUnlockCode does the same).

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const mentorCodeStepSeconds = 300;

int mentorCodeStep(DateTime at) =>
    at.millisecondsSinceEpoch ~/ 1000 ~/ mentorCodeStepSeconds;

/// Seconds until the code shown at [at] changes.
int mentorCodeSecondsLeft(DateTime at) =>
    mentorCodeStepSeconds -
    (at.millisecondsSinceEpoch ~/ 1000) % mentorCodeStepSeconds;

String mentorUnlockCode(String seed, int step) {
  final message = ByteData(8)..setInt64(0, step);
  final hash = Hmac(
    sha256,
    utf8.encode(seed),
  ).convert(message.buffer.asUint8List()).bytes;
  final o = hash[31] & 0x0f;
  final value =
      ((hash[o] & 0x7f) << 24) |
      (hash[o + 1] << 16) |
      (hash[o + 2] << 8) |
      hash[o + 3];
  return (value % 1000000).toString().padLeft(6, '0');
}

/// Whether [code] fits any of [seeds] now, a step before or after (the
/// two clocks may differ a little).
bool mentorCodeMatches(Iterable<String> seeds, String code, DateTime now) {
  final clean = code.replaceAll(RegExp(r'\D'), '');
  if (clean.length != 6) return false;
  final step = mentorCodeStep(now);
  for (final seed in seeds) {
    for (final s in [step - 1, step, step + 1]) {
      if (mentorUnlockCode(seed, s) == clean) return true;
    }
  }
  return false;
}
