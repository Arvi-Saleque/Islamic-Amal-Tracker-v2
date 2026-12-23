import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_models.dart';
import 'quran_audio_player.dart';

/// The short ayah a reciter's sample plays: Al-Ikhlas 1.
const quranAudioSampleAyah = QuranRef(112, 1);

/// A one-ayah sample of a reciter on "কারি ও অডিওর মান" (audio UI Scene
/// 04). It is not a second listening engine: it uses the same engine class
/// on its own short-lived instance for one file, so the shared listening
/// session keeps its range, place and options. If that session is playing,
/// it is paused for the sample and goes on from the same place afterwards.
/// One sample at a time; starting another stops the one before.
class QuranReciterSample extends ChangeNotifier {
  QuranReciterSample({
    required QuranAudioEngine Function() engine,
    required QuranData data,
    this.listening,
    this.local,
  }) : _newEngine = engine,
       _data = data;

  final QuranAudioEngine Function() _newEngine;
  final QuranData _data;

  /// The shared listening player, if it exists.
  final QuranAudioController? listening;

  /// Puts the phone's own file first (download > cache), as for listening.
  final Future<QuranAudioPlan> Function(QuranAudioPlan plan)? local;

  QuranAudioEngine? _engine;
  final _subs = <StreamSubscription<Object?>>[];
  List<Uri> _urls = const [];
  int _try = 0;
  int _run = 0;
  bool _pausedListening = false;
  bool _disposed = false;

  /// The reciter whose sample is loading or playing.
  String? get playingId => _playingId;
  String? _playingId;

  /// The reciter whose sample could not be played (last try).
  String? get failedId => _failedId;
  String? _failedId;

  bool get loading => _loading;
  bool _loading = false;

  QuranAudioEngine _ensureEngine() {
    final existing = _engine;
    if (existing != null) return existing;
    final e = _newEngine();
    _subs
      ..add(
        e.processingStream.listen((p) {
          if (p == QuranEngineProcessing.ready && _loading) {
            _loading = false;
            _notify();
          } else if (p == QuranEngineProcessing.completed &&
              _playingId != null) {
            unawaited(stop());
          }
        }),
      )
      ..add(e.errorStream.listen((_) => unawaited(_next())));
    return _engine = e;
  }

  /// Plays [reciterId]'s sample, or stops it when it is the one playing.
  Future<void> toggle(String reciterId, QuranAudioQuality quality) async {
    if (_playingId == reciterId) return stop();
    final run = ++_run;
    final plan = planQuranAudio(
      data: _data,
      start: quranAudioSampleAyah,
      end: quranAudioSampleAyah,
      reciterId: reciterId,
      quality: quality,
      withBismillah: false,
    );
    if (!plan.isValid || plan.clips.isEmpty) {
      _failedId = reciterId;
      _notify();
      return;
    }
    _playingId = reciterId;
    _failedId = null;
    _loading = true;
    _notify();
    await _pauseListening();
    var resolved = plan;
    try {
      resolved = await local?.call(plan) ?? plan;
    } on Object {
      resolved = plan;
    }
    if (run != _run || _disposed) return;
    // Plain files only: no cache file for a sample.
    _urls = [for (final c in resolved.clips.first.candidates) c.url];
    _try = -1;
    await _next();
  }

  /// The next file for the sample (download, then the sources in order).
  Future<void> _next() async {
    final id = _playingId;
    if (id == null) return;
    final run = _run;
    _try++;
    if (_try >= _urls.length) {
      await stop();
      _failedId = id;
      _notify();
      return;
    }
    final e = _ensureEngine();
    try {
      await e.load([QuranEngineItem(_urls[_try])]);
      if (run != _run || _disposed) return;
      await e.play();
    } on Object {
      if (run == _run && !_disposed) await _next();
    }
  }

  Future<void> _pauseListening() async {
    final l = listening;
    if (l == null || _pausedListening) return;
    final s = l.value.status;
    if (s == QuranAudioStatus.playing || s == QuranAudioStatus.buffering) {
      _pausedListening = true;
      await l.playPause();
    }
  }

  Future<void> _resumeListening() async {
    final l = listening;
    if (l == null || !_pausedListening) return;
    _pausedListening = false;
    if (l.value.status == QuranAudioStatus.paused) await l.playPause();
  }

  Future<void> stop() async {
    _run++;
    final wasPlaying = _playingId != null;
    _playingId = null;
    _loading = false;
    if (wasPlaying) _notify();
    final e = _engine;
    if (e != null) {
      try {
        await e.stop();
      } on Object {
        // Already stopped.
      }
    }
    await _resumeListening();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(stop());
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    final e = _engine;
    _engine = null;
    if (e != null) unawaited(e.dispose());
    super.dispose();
  }
}

/// Makes the sample's engine; tests replace it.
final quranAudioSampleEngineProvider = Provider<QuranAudioEngine Function()>(
  (ref) => JustAudioQuranEngine.new,
);
