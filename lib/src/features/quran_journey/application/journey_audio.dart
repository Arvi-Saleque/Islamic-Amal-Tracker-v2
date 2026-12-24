import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran/data/quran_audio_library.dart';
import '../../quran/data/quran_audio_player.dart';
import '../../quran/data/quran_audio_prefs.dart';
import '../../quran/data/quran_audio_service.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/domain/quran_audio.dart';
import '../../quran/domain/quran_models.dart';
import '../../quran/domain/quran_reading_time.dart';
import '../domain/journey_active_time.dart';
import '../domain/journey_completion.dart';
import '../domain/journey_models.dart';
import 'journey_controller.dart';

/// Daily Quran Journey J3: listening and listen-along on the app's one
/// audio player (`QuranAudioController`), never a second one.
///
/// The journey asks the player to recite from its position; this file
/// watches what the player does and tells the journey: time counts while
/// an ayah really plays (not buffering, not paused, not in the practice
/// pause), an ayah counts once it is heard to its own end without a jump
/// forward inside it, the ayahs after a skipped one don't count, and once
/// the day's target is reached the recitation stops at that ayah's end.
/// Hearing an ayah never marks it as *read* (reading time and the app's
/// reading log are separate).

/// How many ayahs one listening plan holds at most (it is planned again
/// from the new place next time).
const journeyAudioPlanAyahs = 400;

/// What one look at the player says.
class JourneyAudioSnapshot {
  const JourneyAudioSnapshot({
    required this.status,
    required this.index,
    required this.position,
    required this.duration,
    required this.heard,
    required this.skipped,
    required this.inGap,
    required this.pauseReason,
    required this.at,
  });

  factory JourneyAudioSnapshot.of(QuranAudioState s, Duration at) =>
      JourneyAudioSnapshot(
        status: s.status,
        index: s.index,
        position: s.position,
        duration: s.duration,
        heard: s.heard,
        skipped: s.skipped,
        inGap: s.inGap,
        pauseReason: s.pauseReason,
        at: at,
      );

  final QuranAudioStatus status;
  final int index;
  final Duration position;
  final Duration? duration;
  final Set<int> heard;
  final Set<int> skipped;
  final bool inGap;
  final QuranPauseReason pauseReason;

  /// Monotonic time of the look.
  final Duration at;
}

/// A clip heard to its end; [seconds] is its audio length when known and
/// trusted (null after a jump inside it).
typedef JourneyHeardClip = ({int clip, double? seconds, bool clean});

/// Pure: turns the player's states into what the journey needs.
class JourneyAudioTracker {
  JourneyAudioSnapshot? _last;
  final Set<int> _seen = {};
  final Set<int> _jumpedInside = {};
  final Map<int, Duration> _lengths = {};

  /// Clips heard before the journey began watching (a plan resumed with
  /// earlier ayahs already heard) are not this session's.
  void ignoreHeard(Iterable<int> clips) => _seen.addAll(clips);

  JourneyActivity activity(JourneyActivity a, JourneyAudioSnapshot s) =>
      a.copyWith(
        audioPlaying: s.status == QuranAudioStatus.playing && !s.inGap,
        audioBuffering:
            s.status == QuranAudioStatus.buffering ||
            s.status == QuranAudioStatus.loading,
        inCall: s.pauseReason == QuranPauseReason.interruption,
      );

  /// The clips newly heard since the last look, in order.
  List<JourneyHeardClip> update(JourneyAudioSnapshot s) {
    final last = _last;
    if (s.duration != null && s.duration! > Duration.zero) {
      _lengths[s.index] = s.duration!;
    }
    // A forward jump inside a clip: its position ran ahead of the clock.
    if (last != null &&
        last.index == s.index &&
        last.status == QuranAudioStatus.playing) {
      final played = s.position - last.position;
      final passed = s.at - last.at;
      if (played > passed + const Duration(milliseconds: 1500)) {
        _jumpedInside.add(s.index);
      }
    }
    _last = s;
    final fresh = s.heard.where((c) => !_seen.contains(c)).toList()..sort();
    _seen.addAll(fresh);
    return [
      for (final c in fresh)
        (
          clip: c,
          seconds: _jumpedInside.contains(c)
              ? null
              : _lengths[c] == null
              ? null
              : _lengths[c]!.inMilliseconds / 1000,
          clean: !_jumpedInside.contains(c) && !s.skipped.contains(c),
        ),
    ];
  }
}

enum JourneyListenResult {
  started,

  /// Something else is playing or paused on the player; ask before
  /// replacing it (the caller passes force after the person agrees).
  conflict,
  noJourney,

  /// A reading session is open: finish it first.
  otherSession,
  notPlayable,
}

@immutable
class JourneyAudioView {
  const JourneyAudioView({
    this.attached = false,
    this.stoppedAtTarget = false,
    this.takenOver = false,
    this.playingRef,
    this.lastHeard,
    this.playing = false,
  });

  /// The recitation is sounding now (not paused or stopped).
  final bool playing;

  /// The journey is watching its own recitation now.
  final bool attached;

  /// The recitation stopped at an ayah's end because the target was
  /// reached; the person may finish or go on.
  final bool stoppedAtTarget;

  /// Another playback replaced the journey's (from the reader, a
  /// bookmark, a playlist); the journey stopped counting.
  final bool takenOver;

  /// The ayah being recited (listen-along follows it).
  final QuranRef? playingRef;
  final QuranRef? lastHeard;

  JourneyAudioView copyWith({
    bool? attached,
    bool? stoppedAtTarget,
    bool? takenOver,
    QuranRef? playingRef,
    QuranRef? lastHeard,
    bool? playing,
  }) => JourneyAudioView(
    attached: attached ?? this.attached,
    stoppedAtTarget: stoppedAtTarget ?? this.stoppedAtTarget,
    takenOver: takenOver ?? this.takenOver,
    playingRef: playingRef ?? this.playingRef,
    lastHeard: lastHeard ?? this.lastHeard,
    playing: playing ?? this.playing,
  );
}

final journeyAudioProvider = NotifierProvider<JourneyAudio, JourneyAudioView>(
  JourneyAudio.new,
);

class JourneyAudio extends Notifier<JourneyAudioView> {
  QuranAudioController? _controller;
  QuranAudioHost? _host;
  QuranAudioPlan? _plan;
  JourneyAudioTracker? _tracker;
  bool _shownTarget = false;
  bool _bangla = true;

  @override
  JourneyAudioView build() {
    ref.onDispose(_detach);
    return const JourneyAudioView();
  }

  JourneyController get _journey =>
      ref.read(journeyControllerProvider.notifier);
  Duration _mono() => ref.read(journeyMonotonicProvider)();

  /// What the player has now that is not the journey's (null = nothing).
  QuranAudioPlan? otherPlayback() {
    final c = ref.read(quranAudioHostProvider).current;
    final s = c?.value;
    if (s == null || s.plan == null) return null;
    final busy =
        s.status != QuranAudioStatus.idle && s.status != QuranAudioStatus.ended;
    if (!busy || _owns(s.plan!)) return null;
    return s.plan;
  }

  bool _owns(QuranAudioPlan plan) {
    final mine = _plan;
    return mine != null &&
        !plan.isPlaylist &&
        plan.range == mine.range &&
        plan.reciterId == mine.reciterId;
  }

  /// Starts (or continues) the journey's recitation from its position.
  /// Starts a listening session when none is open. With something else on
  /// the player, returns [JourneyListenResult.conflict] unless [force]:
  /// the other playback is never replaced without the person's yes (its
  /// own place stays in the player's saved session).
  Future<JourneyListenResult> listen({
    bool force = false,
    required bool bangla,
    JourneyMode? mode,
  }) async {
    _bangla = bangla;
    final view = ref.read(journeyControllerProvider);
    final j = view.journey;
    if (j == null) return JourneyListenResult.noJourney;
    final live = view.live;
    if (live != null && !journeyIsListening(live.mode)) {
      return JourneyListenResult.otherSession;
    }
    if (!force && otherPlayback() != null) return JourneyListenResult.conflict;
    if (live == null) {
      final m = mode ?? j.config.mode;
      final ok = await _journey.start(
        mode: journeyIsListening(m) ? m : JourneyMode.listenAlong,
      );
      if (!ok) return JourneyListenResult.otherSession;
    }
    final data = await ref.read(quranDataProvider.future);
    final now = ref.read(journeyControllerProvider).live!;
    final start = now.position;
    final endIndex = math.min(
      data.indexOf(j.config.range.end),
      data.indexOf(start) + journeyAudioPlanAyahs - 1,
    );
    final choice = await ref.read(quranAudioChoiceStoreProvider).load();
    var plan = planQuranAudio(
      data: data,
      start: start,
      end: data.refAt(endIndex),
      reciterId: j.config.reciterId ?? choice.reciterId,
      quality: choice.quality,
    );
    if (!plan.isValid) return JourneyListenResult.notPlayable;
    try {
      final lib = await ref.read(quranAudioLibraryProvider.future);
      plan = (await lib.resolve(plan)).plan;
    } on Object {
      // Streaming only; the player tries each source itself.
    }
    final host = ref.read(quranAudioHostProvider);
    final controller = await host.obtain(QuranAudioLabels(bangla: bangla));
    _detach();
    _host = host;
    _plan = plan;
    _shownTarget = false;
    final at = plan.clips.indexWhere((c) => !c.isBismillah && c.ref == start);
    controller.note('journey listen $start');
    await controller.start(plan, fromClip: at < 0 ? 0 : at);
    _attach(controller);
    _setAlbum();
    state = JourneyAudioView(attached: true, playingRef: start);
    return JourneyListenResult.started;
  }

  void _attach(QuranAudioController controller) {
    _controller = controller;
    final tracker = JourneyAudioTracker()..ignoreHeard(controller.value.heard);
    _tracker = tracker;
    controller.addListener(_onAudio);
    _onAudio();
  }

  void _detach() {
    _controller?.removeListener(_onAudio);
    _controller = null;
    _tracker = null;
    final host = _host;
    if (host is BackgroundQuranAudioHost) host.setJourneyAlbum(null, null);
  }

  void _setAlbum() {
    final host = _host;
    if (host is! BackgroundQuranAudioHost) return;
    host.setJourneyAlbum(_plan, _bangla ? 'আজকের কুরআন' : "Today's Quran");
  }

  void _onAudio() {
    final c = _controller;
    final tracker = _tracker;
    final plan = _plan;
    if (c == null || tracker == null || plan == null) return;
    final s = c.value;
    if (s.plan == null || !_owns(s.plan!)) {
      // Another playback took the player: stop counting, keep the place.
      _journey.reportActivity(
        (a) => a.copyWith(audioPlaying: false, audioBuffering: false),
      );
      _detach();
      state = state.copyWith(attached: false, takenOver: true, playing: false);
      return;
    }
    final snap = JourneyAudioSnapshot.of(s, _mono());
    _journey.reportActivity((a) => tracker.activity(a, snap));
    final heard = tracker.update(snap);
    final clip = s.clip;
    if (clip != null && !clip.isBismillah && clip.ref != state.playingRef) {
      state = state.copyWith(playingRef: clip.ref);
    }
    final playing =
        s.status == QuranAudioStatus.playing ||
        s.status == QuranAudioStatus.buffering;
    if (playing != state.playing) state = state.copyWith(playing: playing);
    if (heard.isNotEmpty) unawaited(_handleHeard(plan, heard, c));
  }

  Future<void> _handleHeard(
    QuranAudioPlan plan,
    List<JourneyHeardClip> heard,
    QuranAudioController c,
  ) async {
    final data = await ref.read(quranDataProvider.future);
    for (final h in heard) {
      if (h.clip >= plan.clips.length) continue;
      final clip = plan.clips[h.clip];
      if (clip.isBismillah) continue;
      final ref0 = clip.ref;
      if (h.clean) {
        final ok = await _journey.confirmNext(ref0);
        if (ok) state = state.copyWith(lastHeard: ref0);
      }
      final seconds = h.seconds;
      if (h.clean && seconds != null) {
        final i = data.indexOf(ref0);
        await _journey.learnRecitation(
          plan.reciterId,
          quranWordsBetween(data, i, i),
          seconds,
        );
      }
    }
    final live = ref.read(journeyControllerProvider).live;
    if (live == null) return;
    final action = journeyAtAyahEnd(
      mode: live.mode,
      targetReached: _journey.targetReached(),
      extended: live.extended,
      alreadyShown: _shownTarget,
      oneAyah: live.oneAyah,
    );
    final status = c.value.status;
    if (action == JourneyBoundaryAction.stopHere &&
        (status == QuranAudioStatus.playing ||
            status == QuranAudioStatus.buffering)) {
      _shownTarget = true;
      // The next ayah has only just begun: paused, back to its start.
      await c.playPause();
      await c.seek(Duration.zero);
      state = state.copyWith(stoppedAtTarget: true);
    }
  }

  /// The person chose to go on after the target: no more stops today.
  Future<void> extendAndContinue() async {
    await _journey.extend();
    final c = _controller;
    state = state.copyWith(stoppedAtTarget: false);
    if (c != null && c.value.status == QuranAudioStatus.paused) {
      await c.playPause();
    }
  }

  /// Pauses or plays the journey's recitation on the shared player.
  Future<void> togglePlay() async {
    final c = _controller;
    if (c == null) return;
    await c.playPause();
  }

  /// Stops the journey's recitation (the session stays open to finish).
  Future<void> stop() async {
    final c = _controller;
    _detach();
    _journey.reportActivity(
      (a) => a.copyWith(audioPlaying: false, audioBuffering: false),
    );
    if (c != null && c.value.status == QuranAudioStatus.playing) {
      await c.playPause();
    }
    state = state.copyWith(attached: false, playing: false);
  }
}
