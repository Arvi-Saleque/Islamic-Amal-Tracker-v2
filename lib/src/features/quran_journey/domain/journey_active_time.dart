import 'dart:math' as math;

import 'journey_models.dart';

/// Daily Quran Journey J2: when a session's time counts.
///
/// - Reading (Arabic, with meaning): only while the reader is on screen,
///   the screen is on and the app is in front, and the person has touched
///   it within the quiet limit. The lock-screen reader is its own surface
///   and reports through J0's events.
/// - Listening: while the recitation is really playing (not buffering,
///   not paused), screen on or off, app in front or not.
/// - Listen-along: like listening (the audio sets the pace), so the
///   screen may turn off; the text is a help, not a condition.
///
/// The quiet limit is not one fixed minute: it grows with the ayah on
/// screen (a long ayah, with its meaning, takes longer) and the user can
/// change the base. When it passes, counting pauses and the screen asks
/// gently "still reading?": yes keeps the quiet time, no drops it.

/// The base quiet limit (seconds); the user's setting may change it.
const journeyDefaultQuietSeconds = 90;
const journeyMinQuietSeconds = 30;
const journeyMaxQuietSeconds = 600;

/// Quiet limit for an ayah expected to take [ayahSeconds]: the base, or
/// twice the ayah, whichever is longer, never over the maximum.
int journeyQuietLimit(
  double ayahSeconds, {
  int base = journeyDefaultQuietSeconds,
}) {
  final b = base.clamp(journeyMinQuietSeconds, journeyMaxQuietSeconds);
  return math.min(
    journeyMaxQuietSeconds,
    math.max(b, (ayahSeconds * 2).ceil()),
  );
}

/// What the phone and the session are doing now.
class JourneyActivity {
  const JourneyActivity({
    this.appInFront = true,
    this.screenOn = true,
    this.readerVisible = true,
    this.audioPlaying = false,
    this.audioBuffering = false,
    this.sessionPaused = false,
    this.inCall = false,
  });

  final bool appInFront;
  final bool screenOn;
  final bool readerVisible;
  final bool audioPlaying;
  final bool audioBuffering;

  /// The person pressed pause.
  final bool sessionPaused;

  /// A phone call or another app took the audio.
  final bool inCall;

  JourneyActivity copyWith({
    bool? appInFront,
    bool? screenOn,
    bool? readerVisible,
    bool? audioPlaying,
    bool? audioBuffering,
    bool? sessionPaused,
    bool? inCall,
  }) => JourneyActivity(
    appInFront: appInFront ?? this.appInFront,
    screenOn: screenOn ?? this.screenOn,
    readerVisible: readerVisible ?? this.readerVisible,
    audioPlaying: audioPlaying ?? this.audioPlaying,
    audioBuffering: audioBuffering ?? this.audioBuffering,
    sessionPaused: sessionPaused ?? this.sessionPaused,
    inCall: inCall ?? this.inCall,
  );
}

bool journeyIsListening(JourneyMode mode) =>
    mode == JourneyMode.listen || mode == JourneyMode.listenAlong;

/// Whether time counts right now (before the quiet check).
bool journeyTimeCounts(JourneyMode mode, JourneyActivity a) {
  if (a.sessionPaused || a.inCall) return false;
  if (journeyIsListening(mode)) return a.audioPlaying && !a.audioBuffering;
  return a.appInFront && a.screenOn && a.readerVisible;
}

/// The counting state of a session: it takes the passing of monotonic
/// time with what the phone was doing, and says how much counted.
class JourneyActiveClock {
  JourneyActiveClock({
    required this.mode,
    required Duration now,
    this.quietLimitSeconds = journeyDefaultQuietSeconds,
  }) : _last = now,
       _lastTouch = now;

  final JourneyMode mode;
  int quietLimitSeconds;
  Duration _last;
  Duration _lastTouch;
  JourneyActivity _activity = const JourneyActivity();

  /// Milliseconds counted and not yet taken.
  int _countedMs = 0;

  /// Quiet milliseconds held while "still reading?" waits for an answer.
  int _heldMs = 0;
  bool _asking = false;

  /// Tags for the pace learning (background, inactivity, call, …).
  final Set<String> tags = {};

  JourneyActivity get activity => _activity;

  /// "Still reading?" is waiting for an answer.
  bool get asking => _asking;
  int get heldSeconds => _heldMs ~/ 1000;

  void _advance(Duration now) {
    final ms = (now - _last).inMilliseconds;
    _last = now;
    if (ms <= 0) return;
    if (!journeyTimeCounts(mode, _activity)) return;
    if (journeyIsListening(mode)) {
      _countedMs += ms;
      return;
    }
    if (_asking) {
      _heldMs += ms;
      return;
    }
    // Up to the quiet limit counts; past it, the rest is held and asked.
    final quietBefore = (now - _lastTouch).inMilliseconds - ms;
    final limitMs = quietLimitSeconds * 1000;
    final room = math.max(0, limitMs - quietBefore);
    if (ms <= room) {
      _countedMs += ms;
    } else {
      _countedMs += room;
      _heldMs += ms - room;
      _asking = true;
      tags.add('inactivity');
    }
  }

  /// Something changed; time up to [now] is counted with the old state.
  void update(Duration now, JourneyActivity activity) {
    _advance(now);
    // Coming back (to the app, the reader, a resumed session) starts the
    // quiet limit afresh: time away was not counted, so it is not quiet.
    if (!journeyTimeCounts(mode, _activity) &&
        journeyTimeCounts(mode, activity)) {
      _lastTouch = now;
    }
    if (!activity.appInFront &&
        _activity.appInFront &&
        !journeyIsListening(mode)) {
      tags.add('background');
    }
    if (activity.audioBuffering && !_activity.audioBuffering) {
      tags.add('buffering');
    }
    if (activity.inCall && !_activity.inCall) tags.add('call');
    _activity = activity;
  }

  /// The person touched the reader (scroll, next, a tap).
  void touch(Duration now) {
    _advance(now);
    _lastTouch = now;
    if (_asking) {
      // Touching again is a "yes, still reading".
      answer(now, stillReading: true);
    }
  }

  /// The answer to "still reading?".
  void answer(Duration now, {required bool stillReading}) {
    _advance(now);
    if (stillReading) _countedMs += _heldMs;
    _heldMs = 0;
    _asking = false;
    _lastTouch = now;
  }

  /// Whole seconds counted since the last take (the rest stays).
  int take(Duration now) {
    _advance(now);
    final whole = _countedMs ~/ 1000;
    _countedMs -= whole * 1000;
    return whole;
  }

  /// Seconds counted and not taken yet, without taking them.
  int peek(Duration now) {
    _advance(now);
    return _countedMs ~/ 1000;
  }
}

/// Many moves in a short time mean skimming or searching, not reading.
class JourneyNavigationWatch {
  final List<Duration> _moves = [];

  /// Records a move; true when there were more than [limit] in [window].
  bool record(
    Duration now, {
    int limit = 6,
    Duration window = const Duration(seconds: 10),
  }) {
    _moves.add(now);
    _moves.removeWhere((t) => now - t > window);
    return _moves.length > limit;
  }
}
