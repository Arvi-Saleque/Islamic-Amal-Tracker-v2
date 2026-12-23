import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_audio_playback.dart';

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

  /// Playback speed; the pitch stays the same.
  Future<void> setSpeed(double speed);

  /// Whether [loadGap] works here (Android); otherwise the controller
  /// times pauses itself.
  bool get supportsGap;

  /// Replaces the playlist with silence of [duration] (media time, so it
  /// is shortened by the speed like any audio). Playing silence keeps the
  /// player, its wake lock and the background service going during a
  /// pause between recitations.
  Future<void> loadGap(Duration duration);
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
enum QuranPauseReason { none, interruption, noisy, sleepTimer }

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
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  bool get supportsGap => Platform.isAndroid;

  @override
  Future<void> loadGap(Duration duration) async {
    await _player.setLoopMode(LoopMode.off);
    await _player.setAudioSources([SilenceAudioSource(duration: duration)]);
  }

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
    this.options = const QuranPlaybackOptions(),
    this.ayahPlay = 1,
    this.rangeCycle = 1,
    this.inGap = false,
    this.gapLeft,
    this.sleep,
    this.sleepEndsAt,
    this.sleepFinishing = false,
    this.heard = const {},
    this.gapTotal,
    this.gapNextClip,
    this.gapNextPlay,
    this.completion,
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

  /// Repeats, pause, speed (Phase 4).
  final QuranPlaybackOptions options;

  /// Which recitation of the current ayah this is (1-based).
  final int ayahPlay;

  /// Which pass through the range this is (1-based).
  final int rangeCycle;

  /// In the pause between two recitations.
  final bool inGap;

  /// Time left in that pause (wall clock).
  final Duration? gapLeft;

  final QuranSleepTimer? sleep;
  final DateTime? sleepEndsAt;

  /// The sleep time is over; the ayah being recited is finished first.
  final bool sleepFinishing;

  /// Clips recited to their end since [plan] was started (audio UI: the
  /// queue's "শোনা হয়েছে"). A clip jumped over, skipped after an error or
  /// stopped half-way is never in it.
  final Set<int> heard;

  /// Set (a new number each time) when the range and all its repeats
  /// played to their natural end (audio UI Scene 20). Never set by a stop,
  /// the sleep timer, an interruption, an error or a new session.
  final int? completion;

  /// The whole length of the pause under way (the practice countdown's
  /// ring), and what plays after it: which clip, which recitation of it.
  final Duration? gapTotal;
  final int? gapNextClip;
  final int? gapNextPlay;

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
    QuranPlaybackOptions? options,
    int? ayahPlay,
    int? rangeCycle,
    bool? inGap,
    Duration? gapLeft,
    bool clearGapLeft = false,
    QuranSleepTimer? sleep,
    DateTime? sleepEndsAt,
    bool clearSleep = false,
    bool? sleepFinishing,
    Set<int>? heard,
    Duration? gapTotal,
    int? gapNextClip,
    int? gapNextPlay,
    bool clearGapNext = false,
    int? completion,
    bool clearCompletion = false,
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
    options: options ?? this.options,
    ayahPlay: ayahPlay ?? this.ayahPlay,
    rangeCycle: rangeCycle ?? this.rangeCycle,
    inGap: inGap ?? this.inGap,
    gapLeft: clearGapLeft ? null : (gapLeft ?? this.gapLeft),
    sleep: clearSleep ? null : (sleep ?? this.sleep),
    sleepEndsAt: clearSleep ? null : (sleepEndsAt ?? this.sleepEndsAt),
    sleepFinishing: clearSleep
        ? false
        : (sleepFinishing ?? this.sleepFinishing),
    heard: heard ?? this.heard,
    gapTotal: clearGapNext ? null : (gapTotal ?? this.gapTotal),
    gapNextClip: clearGapNext ? null : (gapNextClip ?? this.gapNextClip),
    gapNextPlay: clearGapNext ? null : (gapNextPlay ?? this.gapNextPlay),
    completion: clearCompletion ? null : (completion ?? this.completion),
  );
}

class QuranAudioController extends ValueNotifier<QuranAudioState> {
  QuranAudioController(
    this._engine, {
    Stopwatch? clock,
    DateTime Function()? now,
    Timer Function(Duration after, void Function() callback)? timer,
  }) : _clock = clock ?? (Stopwatch()..start()),
       _now = now ?? DateTime.now,
       _timer = timer ?? Timer.new,
       super(const QuranAudioState()) {
    _subs = [
      _engine.currentIndexStream.listen(_onIndex),
      _engine.processingStream.listen(_onProcessing),
      _engine.playingStream.listen(_onPlaying),
      _engine.positionStream.listen((p) {
        if (_gapLoaded) {
          final left = (_gapMedia - p) * (1 / value.options.speed);
          value = value.copyWith(
            gapLeft: left.isNegative ? Duration.zero : left,
          );
        } else if (value.status != QuranAudioStatus.error) {
          value = value.copyWith(position: p);
        }
      }),
      _engine.durationStream.listen((d) {
        if (_gapLoaded) return;
        if (d != null) _clipDuration = d;
        value = value.copyWith(duration: d, clearDuration: d == null);
      }),
      _engine.errorStream.listen(_onError),
    ];
  }

  final QuranAudioEngine _engine;
  final Stopwatch _clock;
  final DateTime Function() _now;
  final Timer Function(Duration after, void Function() callback) _timer;

  // Phase 4: repeats, pauses, sleep timer.

  /// One ayah is loaded at a time (repeats or pauses are on, or the sleep
  /// timer is finishing the ayah); otherwise the whole range is one
  /// playlist, as before.
  bool get _stepped => value.options.stepped || _forceStep;
  bool _forceStep = false;

  /// The engine holds the silence of a pause.
  bool _gapLoaded = false;
  Duration _gapMedia = Duration.zero;

  /// Where to go when the pause ends.
  _Next? _afterGap;

  /// Pause timed here (no silence support): its timer and time left.
  Timer? _gapTimer;
  Duration? _gapTimerLeft;
  DateTime? _gapTimerFrom;

  /// Length of the ayah just recited (for the adaptive pause).
  Duration? _clipDuration;
  Timer? _sleepTimer;
  int _sleepGen = 0;
  bool _stopAfterAyah = false;

  /// A completion is being handled (just_audio may report it twice).
  bool _finishing = false;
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
  ///
  /// [skip]: clips left out from the start (the "listen to the remaining
  /// ayahs" of a partial completion, Scene 20), in the range's own order.
  Future<void> start(
    QuranAudioPlan plan, {
    int fromClip = 0,
    Duration position = Duration.zero,
    bool play = true,
    bool keepSleepTimer = false,
    bool keepOptions = false,
    Set<int> skip = const {},
    Set<int> heard = const {},
  }) async {
    if (!plan.isValid || plan.clips.isEmpty) return;
    final options = _optionsFor(plan, keep: keepOptions);
    // A new session never takes over an old sleep timer; the same session
    // in another recording (a reciter change) keeps it.
    if (!keepSleepTimer && value.sleep != null) setSleepTimer(null);
    final clip = fromClip.clamp(0, plan.clips.length - 1);
    _cancelGap();
    _stopAfterAyah = false;
    _forceStep = false;
    value = QuranAudioState(
      plan: plan,
      status: QuranAudioStatus.loading,
      sourceOf: List.filled(plan.clips.length, 0),
      skipped: {
        for (final c in skip)
          if (c >= 0 && c < plan.clips.length) c,
      },
      // Ayahs already heard in an earlier session of this range (the
      // remaining ayahs of a partial completion) stay heard.
      heard: {
        for (final c in heard)
          if (c >= 0 && c < plan.clips.length) c,
      },
      log: value.log,
      options: options,
      sleep: value.sleep,
      sleepEndsAt: value.sleepEndsAt,
    );
    await _engine.setSpeed(value.options.speed);
    _log(
      'start ${plan.queue == null ? plan.range : 'playlist ${plan.queue!.name}'} '
      '${plan.reciterId} ${plan.quality.kbps}k'
      '${clip == 0 && position == Duration.zero ? '' : ' from #$clip'}',
    );
    _resumeClip = clip;
    _resumeAt = position;
    await _loadFrom(clip, position, play: play);
  }

  /// The listener's own options, kept aside while a playlist with its own
  /// settings plays (Playlist Phase 05) and given back when anything else
  /// starts.
  QuranPlaybackOptions? _listenerOptions;

  /// The options [plan] plays with. A playlist with its own settings uses
  /// them (the listener's speed unless it has its own); anything else
  /// gets the listener's options back. [keep]: the same session again
  /// (a reciter change), as it is now.
  QuranPlaybackOptions _optionsFor(QuranAudioPlan plan, {required bool keep}) {
    if (keep) return value.options;
    final queue = plan.queue;
    final own = queue?.options;
    if (own != null) {
      final mine = _listenerOptions ??= value.options;
      return queue!.ownSpeed ? own : own.copyWith(speed: mine.speed);
    }
    final back = _listenerOptions ?? value.options;
    _listenerOptions = null;
    return back;
  }

  /// Marks [clip] as recited to its end.
  void _markHeard(int clip) {
    if (value.heard.contains(clip)) return;
    value = value.copyWith(heard: {...value.heard, clip});
  }

  /// Set while a jump moves the engine, so the move is not taken for the
  /// ayah before it ending.
  bool _jumping = false;

  Future<void> _loadFrom(
    int clip,
    Duration position, {
    required bool play,
  }) async {
    final plan = value.plan;
    if (plan == null) return;
    _cancelGap();
    _jumping = false;
    var items = <QuranEngineItem>[];
    var itemClips = <int>[];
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
    var startItem = itemClips.indexWhere((c) => c >= clip);
    if (startItem >= 0 && _stepped) {
      // Only this ayah: the controller decides what comes after it.
      items = [items[startItem]];
      itemClips = [itemClips[startItem]];
      startItem = 0;
    }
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
    if (_gapLoaded) return;
    if (item == null || item >= _itemClips.length) return;
    final clip = _itemClips[item];
    if (clip != value.index) {
      // The playlist moved on by itself: the ayah before was heard whole.
      if (!_jumping && clip > value.index) _markHeard(value.index);
      _jumping = false;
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
      if (s != QuranAudioStatus.ended && !_finishing) {
        _finishing = true;
        final o = value.options;
        final lastPass = !o.rangeForever && value.rangeCycle >= o.rangePlays;
        if (!_stepped && !_gapLoaded && !_inTimedGap && lastPass) {
          // The playlist (the whole range) is done and no pass is left.
          final bySleep = value.sleep?.endOfRange == true;
          if (bySleep) value = value.copyWith(clearSleep: true);
          _markHeard(value.index);
          _ended(complete: !bySleep);
        } else {
          unawaited(_onFinished(_loadGen));
        }
      }
      return;
    }
    _finishing = false;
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
    if (_gapLoaded) {
      // The silence itself failed: go on as if the pause ended.
      _log('pause failed: ${e.message}');
      await _gapDone(_loadGen);
      return;
    }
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

  // ---- Phase 4: what comes after a recitation ----

  /// The next clip after [clip] that is not skipped (null: none).
  int? _nextClip(int clip) {
    final plan = value.plan!;
    for (var i = clip + 1; i < plan.clips.length; i++) {
      if (!value.skipped.contains(i)) return i;
    }
    return null;
  }

  /// What plays after [clip] finished, or null at the very end.
  _Next? _nextAfter(int clip) {
    final plan = value.plan!;
    final o = value.options;
    final c = plan.clips[clip];
    // The bismillah file is recited once before ayah 1, never repeated.
    if (_stepped &&
        !c.isBismillah &&
        (o.ayahForever || value.ayahPlay < o.ayahPlays)) {
      return _Next(clip, value.ayahPlay + 1, value.rangeCycle, same: true);
    }
    final n = _nextClip(clip);
    if (n != null) return _Next(n, 1, value.rangeCycle);
    return _wrap();
  }

  /// Back to the start for another pass, if one is left.
  _Next? _wrap() {
    // A playlist stops after its last entry, unless its own settings
    // (Phase 05) play it more than once.
    final plan = value.plan;
    if (plan != null && plan.isPlaylist && plan.queue!.options == null) {
      return null;
    }
    final o = value.options;
    if (!o.rangeForever && value.rangeCycle >= o.rangePlays) return null;
    final first = _nextClip(-1);
    if (first == null) return null;
    return _Next(first, 1, value.rangeCycle + 1, wrap: true);
  }

  /// The engine finished what it held: a recitation, or a pause.
  Future<void> _onFinished(int gen) async {
    // Not inside the engine's own event: what follows loads and plays.
    await Future<void>.value();
    final plan = value.plan;
    if (plan == null || _disposed || gen != _loadGen) return;
    // Stopped by the sleep timer: nothing goes on by itself.
    if (value.pauseReason == QuranPauseReason.sleepTimer) return;
    if (_gapLoaded) {
      await _gapDone(gen);
      return;
    }
    final clip = value.index;
    _markHeard(clip);
    final next = _nextAfter(clip);
    if (_stopAfterAyah) {
      await _sleepStopAt(next);
      return;
    }
    if (next == null || (next.wrap && value.sleep?.endOfRange == true)) {
      final bySleep = value.sleep?.endOfRange == true;
      if (next != null) {
        _log('sleep timer: end of range');
        value = value.copyWith(clearSleep: true);
      }
      _ended(complete: next == null && !bySleep);
      return;
    }
    final gapOn =
        value.options.gap != QuranGapMode.off && !plan.clips[clip].isBismillah;
    if (gapOn) {
      await _startGap(next, gen);
    } else {
      await _go(next, fromGap: false);
    }
  }

  static int _completions = 0;

  /// [complete]: the range and its repeats played to their natural end
  /// (not cut by the sleep timer), so the completion sheet may show.
  void _ended({bool complete = false}) {
    value = value.copyWith(
      status: QuranAudioStatus.ended,
      inGap: false,
      clearGapLeft: true,
      clearGapNext: true,
      completion: complete ? ++_completions : null,
      clearCompletion: !complete,
    );
    _log('end of range');
    // Nothing past the range is loaded; pause so the engine stays put on
    // the last ayah.
    unawaited(_engine.pause());
  }

  Future<void> _go(_Next next, {required bool fromGap}) async {
    value = value.copyWith(
      ayahPlay: next.ayahPlay,
      rangeCycle: next.cycle,
      inGap: false,
      clearGapLeft: true,
      clearGapNext: true,
    );
    final ayah = _clipName(next.clip);
    if (next.same) {
      _log('$ayah repeat ${next.ayahPlay}');
    } else if (next.wrap) {
      _log('range pass ${next.cycle}');
    }
    if (next.same && !fromGap && _itemClips.length == 1) {
      // The same file is still loaded: play it again (no reload, no
      // network). Seeking leaves the "completed" state.
      _processing = QuranEngineProcessing.ready;
      _finishing = false;
      await _engine.seek(Duration.zero);
      await _engine.play();
      return;
    }
    await _loadFrom(next.clip, Duration.zero, play: true);
  }

  Future<void> _startGap(_Next next, int gen) async {
    final o = value.options;
    final real =
        o.gap.fixed ??
        (_clipDuration ?? const Duration(seconds: 3)) * (1 / o.speed);
    _afterGap = next;
    value = value.copyWith(
      inGap: true,
      gapLeft: real,
      gapTotal: real,
      gapNextClip: next.clip,
      gapNextPlay: next.ayahPlay,
      status: QuranAudioStatus.playing,
    );
    _log('pause ${(real.inMilliseconds / 1000).toStringAsFixed(1)}s');
    if (_engine.supportsGap) {
      _gapLoaded = true;
      _gapMedia = real * o.speed;
      final g = ++_loadGen;
      _itemClips = [value.index];
      try {
        await _engine.loadGap(_gapMedia);
      } catch (e) {
        if (g != _loadGen || _disposed) return;
        _log('pause failed: $e');
        await _gapDone(g);
        return;
      }
      if (g != _loadGen || _disposed) return;
      await _engine.play();
    } else {
      _gapTimerLeft = real;
      _runGapTimer();
    }
  }

  void _runGapTimer() {
    final left = _gapTimerLeft;
    if (left == null) return;
    _gapTimer?.cancel();
    _gapTimerFrom = _now();
    final g = _loadGen;
    _gapTimer = _timer(left, () {
      if (g != _loadGen || _disposed) return;
      _gapTimer = null;
      _gapTimerLeft = null;
      unawaited(_gapDone(g));
    });
  }

  /// Holds a pause timed here (the listener or an interruption paused).
  void _holdGapTimer() {
    final t = _gapTimer;
    final left = _gapTimerLeft;
    if (t == null || left == null) return;
    t.cancel();
    _gapTimer = null;
    final used = _now().difference(_gapTimerFrom ?? _now());
    _gapTimerLeft = used >= left ? Duration.zero : left - used;
    value = value.copyWith(gapLeft: _gapTimerLeft);
  }

  bool get _inTimedGap => _gapTimerLeft != null;

  Future<void> _gapDone(int gen) async {
    if (gen != _loadGen || _disposed) return;
    _gapLoaded = false;
    final next = _afterGap;
    _afterGap = null;
    if (next == null) return;
    await _go(next, fromGap: true);
  }

  /// Drops a pause in progress (a new load, a jump, stop).
  void _cancelGap() {
    _gapTimer?.cancel();
    _gapTimer = null;
    _gapTimerLeft = null;
    _gapLoaded = false;
    _afterGap = null;
    if (value.inGap || value.gapTotal != null) {
      value = value.copyWith(
        inGap: false,
        clearGapLeft: true,
        clearGapNext: true,
      );
    }
  }

  /// Repeats, pause and speed. Takes effect from the next recitation; a
  /// change between "one playlist" and "one ayah at a time" reloads the
  /// ayah now playing at the same place.
  Future<void> setOptions(QuranPlaybackOptions options) async {
    final old = value.options;
    if (options == old) return;
    // A change while a playlist with its own settings plays is for that
    // session only; any other change is the listener's own choice.
    if (value.plan?.queue?.options == null) _listenerOptions = null;
    final wasStepped = _stepped;
    value = value.copyWith(options: options);
    _log('options: $options');
    if (options.speed != old.speed) await _engine.setSpeed(options.speed);
    final s = value.status;
    final active =
        s == QuranAudioStatus.playing ||
        s == QuranAudioStatus.buffering ||
        s == QuranAudioStatus.paused ||
        s == QuranAudioStatus.loading;
    if (wasStepped != _stepped && active && !value.inGap) {
      await _loadFrom(
        value.index,
        _engine.position,
        play: s != QuranAudioStatus.paused,
      );
    }
  }

  // ---- Phase 4: sleep timer ----

  /// Starts, replaces or (null) cancels the sleep timer.
  void setSleepTimer(QuranSleepTimer? timer) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    final gen = ++_sleepGen;
    if (_stopAfterAyah) {
      _stopAfterAyah = false;
      _forceStep = false;
    }
    if (timer == null) {
      if (value.sleep != null) _log('sleep timer off');
      value = value.copyWith(clearSleep: true);
      return;
    }
    DateTime? endsAt;
    if (timer.after case final d?) {
      endsAt = _now().add(d);
      _sleepTimer = _timer(d, () {
        if (gen != _sleepGen || _disposed) return;
        _sleepTimer = null;
        unawaited(_onSleepTime());
      });
    }
    value = value
        .copyWith(clearSleep: true)
        .copyWith(sleep: timer, sleepEndsAt: endsAt);
    _log('sleep timer: $timer');
  }

  /// Adds [more] to a running timed sleep timer (its deadline moves; the
  /// ring keeps the whole length). A timer that had run out and is waiting
  /// for the ayah to finish starts counting again.
  void extendSleepTimer(Duration more) {
    final t = value.sleep;
    final ends = value.sleepEndsAt;
    final total = t?.after;
    if (t == null || total == null) return;
    final now = _now();
    final base = ends == null || ends.isBefore(now) ? now : ends;
    final left = base.add(more).difference(now);
    final wasFinishing = value.sleepFinishing;
    final forced = _forceStep;
    setSleepTimer(QuranSleepTimer.after(left, finishAyah: t.finishAyah));
    if (wasFinishing) {
      value = value.copyWith(sleepFinishing: false);
      // The ayah was loaded alone to stop after it: give the range back.
      if (forced && !_stepped) {
        unawaited(_loadFrom(value.index, _engine.position, play: true));
      }
    }
    value = value.copyWith(
      sleep: QuranSleepTimer.after(
        (wasFinishing ? Duration.zero : total) + more,
        finishAyah: t.finishAyah,
      ),
    );
    _log('sleep timer +${more.inMinutes} min');
  }

  /// Ends the pause between recitations now and plays what was planned
  /// after it (the same ayah's next recitation, or the next ayah); never
  /// moves further than that.
  Future<void> skipGap() async {
    final next = _afterGap;
    if (!value.inGap || next == null) return;
    _log('pause skipped');
    _cancelGap();
    await _go(next, fromGap: true);
  }

  Future<void> _onSleepTime() async {
    final s = value.status;
    final active =
        s == QuranAudioStatus.playing ||
        s == QuranAudioStatus.buffering ||
        s == QuranAudioStatus.loading;
    final finishAyah = value.sleep?.finishAyah ?? false;
    if (!active) {
      _log('sleep timer: time up (not playing)');
      value = value.copyWith(clearSleep: true);
      return;
    }
    if (finishAyah && !value.inGap) {
      _stopAfterAyah = true;
      value = value.copyWith(sleepFinishing: true);
      _log('sleep timer: finishing this ayah');
      if (!_stepped) {
        // Stop after this ayah: load it alone from where it is.
        _forceStep = true;
        await _loadFrom(value.index, _engine.position, play: true);
      }
      return;
    }
    _cancelGap();
    await _engine.pause();
    _sleepPaused();
  }

  void _sleepPaused() {
    value = value.copyWith(
      status: QuranAudioStatus.paused,
      pauseReason: QuranPauseReason.sleepTimer,
      clearSleep: true,
      inGap: false,
      clearGapLeft: true,
      clearGapNext: true,
    );
    _log('sleep timer: paused');
  }

  /// The ayah the sleep timer waited for is done: stop, ready to go on
  /// from what would have come next (nothing plays by itself).
  Future<void> _sleepStopAt(_Next? next) async {
    _stopAfterAyah = false;
    _forceStep = false;
    if (next == null || next.wrap) {
      value = value.copyWith(clearSleep: true);
      _log('sleep timer: ayah finished');
      _ended();
      return;
    }
    value = value.copyWith(ayahPlay: next.ayahPlay, rangeCycle: next.cycle);
    await _loadFrom(next.clip, Duration.zero, play: false);
    _sleepPaused();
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
    // Only from the error itself: a second tap while it loads does nothing.
    if (clip == null || value.status != QuranAudioStatus.error) return;
    final sources = [...value.sourceOf]..[clip] = 0;
    value = value.copyWith(sourceOf: sources);
    _log('${_clipName(clip)} retry');
    await _loadFrom(_resumeClip, _resumeAt, play: true);
  }

  /// After an error: the person chose to go on without the failed clip.
  /// Whether the failed clip has another clip after it in this pass to
  /// go on with (never past the range's end).
  bool get canSkipFailed {
    final clip = value.errorIndex;
    if (clip == null || value.plan == null) return false;
    return _resumeClip != clip || _nextClip(clip) != null;
  }

  Future<void> skipFailed() async {
    final clip = value.errorIndex;
    final plan = value.plan;
    if (clip == null || plan == null) return;
    if (value.status != QuranAudioStatus.error || !canSkipFailed) return;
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
    if (_inTimedGap) {
      // A pause timed here: hold or go on with it.
      if (_gapTimer != null) {
        _holdGapTimer();
        value = value.copyWith(status: QuranAudioStatus.paused);
      } else {
        value = value.copyWith(
          status: QuranAudioStatus.playing,
          pauseReason: QuranPauseReason.none,
        );
        _runGapTimer();
      }
      return;
    }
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
    var cycle = value.rangeCycle;
    if (clip >= plan.clips.length && step > 0) {
      // Next on the last ayah: the next pass, if one is left.
      final wrap = _wrap();
      if (wrap == null) return;
      clip = wrap.clip;
      cycle = wrap.cycle;
    }
    if (clip < 0 || clip >= plan.clips.length) return;
    final manual =
        _stepped ||
        value.inGap ||
        cycle != value.rangeCycle ||
        value.status == QuranAudioStatus.error ||
        value.status == QuranAudioStatus.ended;
    value = value.copyWith(ayahPlay: 1, rangeCycle: cycle);
    if (manual) {
      _log('${step > 0 ? 'next' : 'previous'} → ${_clipName(clip)}');
      await _loadFrom(clip, Duration.zero, play: true);
      return;
    }
    final item = _itemClips.indexOf(clip);
    if (item < 0) return;
    _jumping = true;
    await _engine.seekToItem(item);
  }

  /// Whether ⏮ / ⏭ can go anywhere (the range's first and last ayah, and
  /// on ⏭ another pass when one is left).
  bool get hasPrevious {
    final plan = value.plan;
    if (plan == null) return false;
    for (var i = value.index - 1; i >= 0; i--) {
      if (!value.skipped.contains(i)) return true;
    }
    return false;
  }

  bool get hasNext {
    final plan = value.plan;
    if (plan == null) return false;
    if (_nextClip(value.index) != null) return true;
    return _wrap() != null;
  }

  /// Plays [clip] of the range now (the queue): from its start, first
  /// recitation, the same pass, options and range. A clip skipped after an
  /// error is played again only when picked here.
  Future<void> jumpTo(int clip) async {
    final plan = value.plan;
    if (plan == null || clip < 0 || clip >= plan.clips.length) return;
    if (value.skipped.contains(clip)) {
      value = value.copyWith(skipped: {...value.skipped}..remove(clip));
    }
    value = value.copyWith(ayahPlay: 1);
    _log('jump → ${_clipName(clip)}');
    await _loadFrom(clip, Duration.zero, play: true);
  }

  /// Playlist: the first clip of the next entry; nothing after the last.
  Future<void> nextEntry() async {
    final queue = value.plan?.queue;
    if (queue == null || queue.entries.isEmpty) return;
    final e = queue.entryAt(value.index);
    if (e + 1 >= queue.entries.length) return;
    _log('next entry → ${e + 2}');
    await jumpTo(queue.entries[e + 1].firstClip);
  }

  /// Playlist: the first clip of the entry before; nothing before the
  /// first.
  Future<void> previousEntry() async {
    final queue = value.plan?.queue;
    if (queue == null || queue.entries.isEmpty) return;
    final e = queue.entryAt(value.index);
    if (e == 0) return;
    _log('previous entry → $e');
    await jumpTo(queue.entries[e - 1].firstClip);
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
        _holdGapTimer();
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
    _cancelGap();
    setSleepTimer(null);
    _forceStep = false;
    await _engine.stop();
    _log('stop');
    // A playlist's own settings end with it.
    final mine = _listenerOptions;
    _listenerOptions = null;
    if (mine != null && mine.speed != value.options.speed) {
      await _engine.setSpeed(mine.speed);
    }
    value = value.copyWith(
      options: mine,
      status: QuranAudioStatus.idle,
      index: 0,
      position: Duration.zero,
      clearError: true,
      clearCompletion: true,
      pauseReason: QuranPauseReason.none,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _gapTimer?.cancel();
    _sleepTimer?.cancel();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    unawaited(_engine.dispose());
    super.dispose();
  }
}

/// What plays after a recitation.
class _Next {
  const _Next(
    this.clip,
    this.ayahPlay,
    this.cycle, {
    this.same = false,
    this.wrap = false,
  });

  final int clip;
  final int ayahPlay;
  final int cycle;

  /// The same ayah again.
  final bool same;

  /// A new pass through the range.
  final bool wrap;
}
