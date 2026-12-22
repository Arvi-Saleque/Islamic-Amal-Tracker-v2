import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../domain/quran_audio.dart';

/// Quran range player, Phase 0 (docs/notes/quran-audio-phase0.md).
///
/// [QuranAudioController] plays a [QuranAudioPlan] as one playlist, so the
/// player (ExoPlayer on Android) moves from ayah to ayah itself and stops
/// after the last clip: nothing past the range is ever loaded.
///
/// Failures are never skipped silently: when a clip fails, the next source
/// of the same clip is tried; when every source failed, playback pauses on
/// that clip with an error, and only the person can retry or skip it.
///
/// It plays in the foreground only (the test page stops it on close).
/// Background play (audio_service) is Phase 1. It does not touch the
/// reminder/alarm audio (audioplayers) and logs nothing to reading logs,
/// stats, streaks or points.

/// One item handed to the engine.
class QuranEngineItem {
  const QuranEngineItem(this.url, {this.start, this.end, this.cacheFile});

  final Uri url;
  final Duration? start;
  final Duration? end;

  /// Keep the streamed file here while it plays (temporary cache).
  final String? cacheFile;
}

enum QuranEngineProcessing { idle, loading, buffering, ready, completed }

/// The thin layer over just_audio, so the controller's rules (fallback,
/// no silent skip, stop at the end) can be tested without a phone.
abstract class QuranAudioEngine {
  Stream<int?> get currentIndexStream;
  Stream<QuranEngineProcessing> get processingStream;
  Stream<bool> get playingStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;

  /// Errors with the index of the item that failed (null if unknown).
  Stream<({int? index, String message})> get errorStream;

  Duration get position;

  Future<void> load(
    List<QuranEngineItem> items, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seekToItem(int index);

  /// Moves inside the item now playing.
  Future<void> seek(Duration position);

  /// 1.0 normal; lower while another sound asks to duck.
  Future<void> setVolume(double volume);
  Future<void> dispose();
}

/// Something outside the app that changed the audio (audio_session).
enum QuranInterruption {
  /// A call, an alarm or another app took the sound (for now or for good).
  pauseBegin,

  /// That other sound has finished. Playback does NOT start again by
  /// itself: the listener presses play.
  pauseEnd,

  /// A short sound (navigation, notification) asks to lower the volume.
  duckBegin,
  duckEnd,

  /// Headphones or a Bluetooth device were disconnected.
  becomingNoisy,
}

/// Why playback is paused, when the listener did not pause it.
enum QuranPauseReason { none, interruption, noisy }

class JustAudioQuranEngine implements QuranAudioEngine {
  /// Interruptions (calls, alarms, other apps, unplugged headphones) are
  /// handled by [QuranAudioController.onInterruption], so the player itself
  /// never starts again after one.
  JustAudioQuranEngine({bool handleInterruptions = false})
    : _player = AudioPlayer(handleInterruptions: handleInterruptions);

  final AudioPlayer _player;

  @override
  Stream<int?> get currentIndexStream => _player.currentIndexStream;

  @override
  Stream<QuranEngineProcessing> get processingStream =>
      _player.processingStateStream.map(
        (s) => switch (s) {
          ProcessingState.idle => QuranEngineProcessing.idle,
          ProcessingState.loading => QuranEngineProcessing.loading,
          ProcessingState.buffering => QuranEngineProcessing.buffering,
          ProcessingState.ready => QuranEngineProcessing.ready,
          ProcessingState.completed => QuranEngineProcessing.completed,
        },
      );

  @override
  Stream<bool> get playingStream => _player.playingStream;

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  @override
  Stream<({int? index, String message})> get errorStream => _player.errorStream
      .map((e) => (index: e.index, message: '${e.code}: ${e.message ?? ''}'));

  @override
  Duration get position => _player.position;

  @override
  Future<void> load(
    List<QuranEngineItem> items, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  }) async {
    final sources = <AudioSource>[
      for (final item in items)
        if (item.start == null && item.end == null)
          item.cacheFile == null
              ? AudioSource.uri(item.url)
              // A stream kept as cache while it plays (Phase 2).
              // ignore: experimental_member_use
              : LockCachingAudioSource(
                  item.url,
                  cacheFile: File(item.cacheFile!),
                )
        else
          // A clipped part of a longer file is not cached.
          ClippingAudioSource(
            child: AudioSource.uri(item.url),
            start: item.start,
            end: item.end,
          ),
    ];
    await _player.setLoopMode(LoopMode.off);
    await _player.setAudioSources(
      sources,
      initialIndex: initialIndex,
      initialPosition: initialPosition,
    );
  }

  @override
  Future<void> play() async {
    // play() completes only when playback pauses or ends; don't wait.
    unawaited(_player.play().catchError((Object _) {}));
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> seekToItem(int index) =>
      _player.seek(Duration.zero, index: index);

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> dispose() => _player.dispose();
}

enum QuranAudioStatus {
  idle,
  loading,
  playing,
  paused,
  buffering,
  ended,
  error,
}

/// One line of the test page's log ("00:12.3 ২:৩১ শুরু").
class QuranAudioLogEntry {
  const QuranAudioLogEntry(this.at, this.message);

  final Duration at;
  final String message;
}

class QuranAudioState {
  const QuranAudioState({
    this.plan,
    this.status = QuranAudioStatus.idle,
    this.index = 0,
    this.position = Duration.zero,
    this.duration,
    this.sourceOf = const [],
    this.errorIndex,
    this.errorMessage,
    this.skipped = const {},
    this.log = const [],
    this.pauseReason = QuranPauseReason.none,
  });

  final QuranAudioPlan? plan;
  final QuranAudioStatus status;

  /// Clip now playing (or paused on).
  final int index;
  final Duration position;
  final Duration? duration;

  /// For each clip, which of its candidates is in use.
  final List<int> sourceOf;

  /// The clip that failed on every source, while [status] is error.
  final int? errorIndex;
  final String? errorMessage;

  /// Clips the person chose to skip after an error.
  final Set<int> skipped;
  final List<QuranAudioLogEntry> log;

  /// Set when something other than the listener paused playback.
  final QuranPauseReason pauseReason;

  QuranAudioClip? get clip {
    final clips = plan?.clips;
    if (clips == null || index < 0 || index >= clips.length) return null;
    return clips[index];
  }

  String? get sourceId {
    final c = clip;
    if (c == null || index >= sourceOf.length) return null;
    final i = sourceOf[index];
    return i < c.candidates.length ? c.candidates[i].sourceId : null;
  }

  QuranAudioState copyWith({
    QuranAudioPlan? plan,
    QuranAudioStatus? status,
    int? index,
    Duration? position,
    Duration? duration,
    bool clearDuration = false,
    List<int>? sourceOf,
    int? errorIndex,
    String? errorMessage,
    bool clearError = false,
    Set<int>? skipped,
    List<QuranAudioLogEntry>? log,
    QuranPauseReason? pauseReason,
  }) => QuranAudioState(
    plan: plan ?? this.plan,
    status: status ?? this.status,
    index: index ?? this.index,
    position: position ?? this.position,
    duration: clearDuration ? null : (duration ?? this.duration),
    sourceOf: sourceOf ?? this.sourceOf,
    errorIndex: clearError ? null : (errorIndex ?? this.errorIndex),
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    skipped: skipped ?? this.skipped,
    log: log ?? this.log,
    pauseReason: pauseReason ?? this.pauseReason,
  );
}

class QuranAudioController extends ValueNotifier<QuranAudioState> {
  QuranAudioController(this._engine, {Stopwatch? clock})
    : _clock = clock ?? (Stopwatch()..start()),
      super(const QuranAudioState()) {
    _subs = [
      _engine.currentIndexStream.listen(_onIndex),
      _engine.processingStream.listen(_onProcessing),
      _engine.playingStream.listen(_onPlaying),
      _engine.positionStream.listen((p) {
        if (value.status != QuranAudioStatus.error) {
          value = value.copyWith(position: p);
        }
      }),
      _engine.durationStream.listen(
        (d) => value = value.copyWith(duration: d, clearDuration: d == null),
      ),
      _engine.errorStream.listen(_onError),
    ];
  }

  final QuranAudioEngine _engine;
  final Stopwatch _clock;
  late final List<StreamSubscription<Object?>> _subs;

  /// The engine's playlist: clip index for each engine item (skipped clips
  /// are left out, so the two can differ).
  List<int> _itemClips = const [];
  bool _playing = false;
  bool _disposed = false;

  /// Adds a line to the test page's log (e.g. a notification button).
  void note(String message) => _log(message);

  void _log(String message) {
    value = value.copyWith(
      log: [...value.log, QuranAudioLogEntry(_clock.elapsed, message)],
    );
  }

  String _clipName(int clip) {
    final c = value.plan?.clips[clip];
    if (c == null) return '#$clip';
    return c.isBismillah ? 'bismillah ${c.ref.surah}' : '${c.ref}';
  }

  /// Loads [plan] and plays from its first clip, or from [fromClip] at
  /// [position] when the listener resumes a saved session.
  Future<void> start(
    QuranAudioPlan plan, {
    int fromClip = 0,
    Duration position = Duration.zero,
  }) async {
    if (!plan.isValid || plan.clips.isEmpty) return;
    final clip = fromClip.clamp(0, plan.clips.length - 1);
    value = QuranAudioState(
      plan: plan,
      status: QuranAudioStatus.loading,
      sourceOf: List.filled(plan.clips.length, 0),
      log: value.log,
    );
    _log(
      'start ${plan.range} ${plan.reciterId} ${plan.quality.kbps}k'
      '${clip == 0 && position == Duration.zero ? '' : ' from #$clip'}',
    );
    _resumeClip = clip;
    _resumeAt = position;
    await _loadFrom(clip, position, play: true);
  }

  Future<void> _loadFrom(
    int clip,
    Duration position, {
    required bool play,
  }) async {
    final plan = value.plan;
    if (plan == null) return;
    final items = <QuranEngineItem>[];
    final itemClips = <int>[];
    for (var i = 0; i < plan.clips.length; i++) {
      if (value.skipped.contains(i)) continue;
      final c = plan.clips[i];
      final which = value.sourceOf[i];
      if (which >= c.candidates.length) continue;
      items.add(
        QuranEngineItem(
          c.candidates[which].url,
          start: c.start,
          end: c.end,
          cacheFile: c.candidates[which].cacheFile,
        ),
      );
      itemClips.add(i);
    }
    final gen = ++_loadGen;
    // The first clip at or after [clip] that is still in the playlist.
    final startItem = itemClips.indexWhere((c) => c >= clip);
    _itemClips = itemClips;
    if (startItem < 0) {
      value = value.copyWith(status: QuranAudioStatus.ended);
      return;
    }
    value = value.copyWith(
      status: QuranAudioStatus.loading,
      index: itemClips[startItem],
      clearError: true,
    );
    try {
      await _engine.load(
        items,
        initialIndex: startItem,
        initialPosition: position,
      );
    } catch (e) {
      // The error also comes on errorStream with its index; if it has no
      // index, it belongs to the item being loaded.
      if (_disposed) return;
      await _fail(itemClips[startItem], '$e', gen);
      return;
    }
    if (_disposed || gen != _loadGen) return;
    if (play) {
      await _engine.play();
    } else {
      value = value.copyWith(status: QuranAudioStatus.paused);
    }
  }

  void _onIndex(int? item) {
    if (item == null || item >= _itemClips.length) return;
    final clip = _itemClips[item];
    if (clip != value.index) {
      value = value.copyWith(index: clip, position: Duration.zero);
    }
    _log('${_clipName(clip)} ▶ (${value.sourceId ?? '-'})');
  }

  void _onPlaying(bool playing) {
    _playing = playing;
    if (playing && value.pauseReason != QuranPauseReason.none) {
      value = value.copyWith(pauseReason: QuranPauseReason.none);
    }
    _syncStatus(null);
  }

  void _onProcessing(QuranEngineProcessing p) => _syncStatus(p);

  QuranEngineProcessing _processing = QuranEngineProcessing.idle;

  void _syncStatus(QuranEngineProcessing? p) {
    if (p != null) _processing = p;
    final s = value.status;
    if (s == QuranAudioStatus.error || s == QuranAudioStatus.idle) return;
    if (_processing == QuranEngineProcessing.completed) {
      if (s != QuranAudioStatus.ended) {
        value = value.copyWith(status: QuranAudioStatus.ended);
        _log('end of range');
        // Nothing past the range is in the playlist; pause so the engine
        // stays put on the last ayah.
        unawaited(_engine.pause());
      }
      return;
    }
    final next = switch (_processing) {
      QuranEngineProcessing.loading => QuranAudioStatus.loading,
      QuranEngineProcessing.buffering =>
        _playing ? QuranAudioStatus.buffering : QuranAudioStatus.paused,
      QuranEngineProcessing.ready =>
        _playing ? QuranAudioStatus.playing : QuranAudioStatus.paused,
      _ => s,
    };
    if (next != s) {
      value = value.copyWith(status: next);
      if (next == QuranAudioStatus.buffering) _log('buffering…');
    }
  }

  Future<void> _onError(({int? index, String message}) e) async {
    if (_disposed) return;
    final item = e.index;
    final clip = item != null && item < _itemClips.length
        ? _itemClips[item]
        : value.index;
    await _fail(clip, e.message, _loadGen);
  }

  /// [clip] failed on its current source: try its next source, else stop
  /// with an error on it. Never moves past it by itself. A clip can fail
  /// while the one before it still plays (the player loads ahead); then
  /// playback goes on from where it was.
  Future<void> _fail(int clip, String message, int gen) async {
    final plan = value.plan;
    if (plan == null || value.status == QuranAudioStatus.idle) return;
    if (gen == _failedGen) return; // the same failure, reported twice
    _failedGen = gen;
    final sources = [...value.sourceOf];
    final tried = plan.clips[clip].candidates;
    _log('${_clipName(clip)} ✗ ${sourceIdOf(clip) ?? '-'}: $message');
    final ahead = clip > value.index;
    _resumeClip = ahead ? value.index : clip;
    _resumeAt = ahead ? _engine.position : Duration.zero;
    if (sources[clip] + 1 < tried.length) {
      sources[clip]++;
      value = value.copyWith(sourceOf: sources);
      _log('${_clipName(clip)} → ${tried[sources[clip]].sourceId}');
      await _loadFrom(_resumeClip, _resumeAt, play: true);
      return;
    }
    await _engine.pause();
    value = value.copyWith(
      status: QuranAudioStatus.error,
      errorIndex: clip,
      errorMessage: message,
    );
  }

  int _loadGen = 0;
  int _failedGen = -1;
  int _resumeClip = 0;
  Duration _resumeAt = Duration.zero;

  String? sourceIdOf(int clip) {
    final c = value.plan?.clips[clip];
    if (c == null || clip >= value.sourceOf.length) return null;
    final i = value.sourceOf[clip];
    return i < c.candidates.length ? c.candidates[i].sourceId : null;
  }

  /// After an error: try the failed clip again from its first source.
  Future<void> retry() async {
    final clip = value.errorIndex;
    if (clip == null) return;
    final sources = [...value.sourceOf]..[clip] = 0;
    value = value.copyWith(sourceOf: sources);
    _log('${_clipName(clip)} retry');
    await _loadFrom(_resumeClip, _resumeAt, play: true);
  }

  /// After an error: the person chose to go on without the failed clip.
  Future<void> skipFailed() async {
    final clip = value.errorIndex;
    final plan = value.plan;
    if (clip == null || plan == null) return;
    value = value.copyWith(skipped: {...value.skipped, clip});
    _log('${_clipName(clip)} skipped by the listener');
    if (_resumeClip != clip) {
      // It failed while the clip before it played: finish that one first.
      await _loadFrom(_resumeClip, _resumeAt, play: true);
    } else {
      await _loadFrom(clip + 1, Duration.zero, play: true);
    }
    if (value.status == QuranAudioStatus.ended) _log('end of range');
  }

  Future<void> playPause() async {
    switch (value.status) {
      case QuranAudioStatus.playing:
      case QuranAudioStatus.buffering:
        await _engine.pause();
      case QuranAudioStatus.paused:
      case QuranAudioStatus.loading:
        await _engine.play();
      case QuranAudioStatus.ended:
        final plan = value.plan;
        if (plan != null) await start(plan);
      case QuranAudioStatus.error:
        await retry();
      case QuranAudioStatus.idle:
        break;
    }
  }

  Future<void> next() => _jump(1);

  Future<void> previous() => _jump(-1);

  Future<void> _jump(int step) async {
    final plan = value.plan;
    if (plan == null) return;
    var clip = value.index + step;
    while (clip >= 0 &&
        clip < plan.clips.length &&
        value.skipped.contains(clip)) {
      clip += step;
    }
    if (clip < 0 || clip >= plan.clips.length) return;
    if (value.status == QuranAudioStatus.error ||
        value.status == QuranAudioStatus.ended) {
      await _loadFrom(clip, Duration.zero, play: true);
      return;
    }
    final item = _itemClips.indexOf(clip);
    if (item < 0) return;
    await _engine.seekToItem(item);
  }

  /// A call, alarm, other app or unplugged headset. Pauses; never resumes
  /// by itself afterwards, so recitation never starts unexpectedly.
  Future<void> onInterruption(QuranInterruption event) async {
    if (value.plan == null) return;
    switch (event) {
      case QuranInterruption.pauseBegin:
      case QuranInterruption.becomingNoisy:
        final active =
            value.status == QuranAudioStatus.playing ||
            value.status == QuranAudioStatus.buffering ||
            value.status == QuranAudioStatus.loading;
        if (!active) return;
        await _engine.pause();
        final reason = event == QuranInterruption.becomingNoisy
            ? QuranPauseReason.noisy
            : QuranPauseReason.interruption;
        value = value.copyWith(
          status: QuranAudioStatus.paused,
          pauseReason: reason,
        );
        _log('paused: ${event.name}');
      case QuranInterruption.pauseEnd:
        if (value.pauseReason == QuranPauseReason.interruption) {
          _log('interruption ended (waiting for play)');
        }
      case QuranInterruption.duckBegin:
        await _engine.setVolume(0.3);
      case QuranInterruption.duckEnd:
        await _engine.setVolume(1);
    }
  }

  /// Moves inside the ayah now playing.
  Future<void> seek(Duration position) async {
    if (value.plan == null) return;
    await _engine.seek(position);
  }

  Future<void> stop() async {
    await _engine.stop();
    _log('stop');
    value = value.copyWith(
      status: QuranAudioStatus.idle,
      index: 0,
      position: Duration.zero,
      clearError: true,
      pauseReason: QuranPauseReason.none,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    unawaited(_engine.dispose());
    super.dispose();
  }
}
