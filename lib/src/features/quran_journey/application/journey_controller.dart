import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../quran/data/quran_repository.dart';
import '../../quran/domain/quran_models.dart';
import '../../quran/data/quran_translation_repository.dart';
import '../../quran/domain/quran_reading_time.dart';
import '../data/journey_store.dart';
import '../domain/journey_active_time.dart';
import '../domain/journey_engine.dart';
import '../domain/journey_models.dart';
import '../domain/journey_pace.dart';

/// Daily Quran Journey J1: the one session controller. Holds the journey,
/// runs at most one session at a time, counts active time on a monotonic
/// clock (a phone clock change never adds or takes time), saves a small
/// checkpoint every [journeyCheckpointEvery], and commits to the journey
/// only when a session ends.

/// The wall clock (day keys, timestamps); tests replace it.
final journeyClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final _monotonic = Stopwatch()..start();

/// A clock that only goes forward (active time); tests replace it.
final journeyMonotonicProvider = Provider<Duration Function()>(
  (ref) =>
      () => _monotonic.elapsed,
);

/// How often a running session is saved, so a killed app loses at most
/// this much time.
const journeyCheckpointEvery = Duration(seconds: 15);

/// The base "still reading?" limit in seconds (J2); grows with long
/// ayahs. Tests and a later setting replace it.
final journeyQuietBaseProvider = Provider<int>(
  (ref) => journeyDefaultQuietSeconds,
);

/// The translation shown with an ayah (by index), for the meaning's share
/// of the reading pace (J2). Null when none is shown.
final journeyTranslationLookupProvider = Provider<String? Function(int)?>((
  ref,
) {
  final shown = ref.watch(quranShownTranslationsProvider);
  if (shown.isEmpty) return null;
  final first = shown.first;
  return first.textAt;
});

/// An interrupted session older than this is counted by itself on the next
/// start (the user is not asked about yesterday's two minutes).
const journeyAutoRecoverAfter = Duration(hours: 6);

@immutable
class JourneyView {
  const JourneyView({
    this.loaded = false,
    this.journey,
    this.live,
    this.interrupted,
    this.newerData = false,
    this.lastStep,
    this.message,
    this.askingStillReading = false,
    this.pace = const JourneyPaceModel(),
  });

  final bool loaded;

  /// "Still reading?" waits for an answer (J2); time is held meanwhile.
  final bool askingStillReading;

  /// The person's learned paces (J2).
  final JourneyPaceModel pace;
  final JourneyState? journey;

  /// The session running (or paused) now in this app.
  final JourneyLiveSession? live;

  /// A session found from an earlier run of the app (killed, crashed),
  /// waiting for "recover" or "continue".
  final JourneyLiveSession? interrupted;

  /// The saved journey is from a newer app: read-only until updated.
  final bool newerData;

  /// What the last move passed over (new surah, range end…).
  final JourneyStep? lastStep;
  final String? message;

  JourneyView copyWith({
    bool? loaded,
    JourneyState? journey,
    bool clearJourney = false,
    JourneyLiveSession? live,
    bool clearLive = false,
    JourneyLiveSession? interrupted,
    bool clearInterrupted = false,
    bool? newerData,
    JourneyStep? lastStep,
    String? message,
    bool? askingStillReading,
    JourneyPaceModel? pace,
  }) => JourneyView(
    loaded: loaded ?? this.loaded,
    journey: clearJourney ? null : journey ?? this.journey,
    live: clearLive ? null : live ?? this.live,
    interrupted: clearInterrupted ? null : interrupted ?? this.interrupted,
    newerData: newerData ?? this.newerData,
    lastStep: lastStep ?? this.lastStep,
    message: message,
    askingStillReading: askingStillReading ?? this.askingStillReading,
    pace: pace ?? this.pace,
  );
}

final journeyControllerProvider =
    NotifierProvider<JourneyController, JourneyView>(JourneyController.new);

class JourneyController extends Notifier<JourneyView> {
  static const _uuid = Uuid();

  JourneyStore get _store => ref.read(journeyStoreProvider);
  DateTime _now() => ref.read(journeyClockProvider)();
  Duration _mono() => ref.read(journeyMonotonicProvider)();

  /// Counts the running session's active time (J2 rules).
  JourneyActiveClock? _clock;
  JourneyActivity _activity = const JourneyActivity();
  final _navigation = JourneyNavigationWatch();
  Timer? _checkpoint;
  Future<void>? _loading;

  /// Serialises writes, so a fast tap never interleaves two commits.
  Future<void> _queue = Future.value();

  Future<T> _serial<T>(Future<T> Function() task) {
    final done = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        done.complete(await task());
      } on Object catch (e, st) {
        done.completeError(e, st);
      }
    });
    return done.future;
  }

  @override
  JourneyView build() {
    ref.onDispose(() => _checkpoint?.cancel());
    return const JourneyView();
  }

  Future<QuranData> _data() => ref.read(quranDataProvider.future);

  /// Reads the journey and any interrupted session (once; again after an
  /// account change with [force]).
  Future<void> load({bool force = false}) {
    if (_loading != null && !force) return _loading!;
    return _loading = _serial(_load);
  }

  Future<void> _load() async {
    final data = await _data();
    final saved = await _store.load(ayahCount: data.ayahCount);
    var journey = saved.state;
    final live = await _store.loadLive();
    JourneyLiveSession? interrupted;
    if (live != null &&
        journey != null &&
        live.journeyId == journey.config.id) {
      final age = _now().difference(live.checkpointAt ?? live.startedAt);
      if (age > journeyAutoRecoverAfter) {
        journey = await _commitLive(
          data,
          journey,
          live,
          JourneySessionOutcome.recovered,
        );
        await _store.clearLive();
      } else {
        interrupted = live.copyWith(running: false);
      }
    } else if (live != null) {
      // The session's journey is gone (deleted, replaced): nothing to add
      // it to.
      await _store.clearLive();
    }
    final pace = await _store.loadPace();
    state = JourneyView(
      loaded: true,
      journey: journey,
      interrupted: interrupted,
      newerData: saved.isNewer,
      pace: pace,
    );
  }

  // ---- journey settings -------------------------------------------------

  Future<bool> createJourney({
    required JourneyScope scope,
    int? number,
    QuranRange? custom,
    int minutes = journeyDefaultMinutes,
    JourneyMode mode = JourneyMode.listenAlong,
    QuranRef? startAt,
  }) => _serial(() async {
    if (state.newerData) return false;
    if (state.live != null || state.interrupted != null) {
      state = state.copyWith(message: 'finish the running session first');
      return false;
    }
    final data = await _data();
    final journey = newJourney(
      data: data,
      id: _uuid.v4(),
      accountId: await _store.accountId(),
      scope: scope,
      number: number,
      custom: custom,
      minutes: minutes,
      mode: mode,
      startAt: startAt,
      now: _now(),
    );
    if (!await _store.save(journey)) return false;
    state = state.copyWith(journey: journey, loaded: true);
    return true;
  });

  Future<void> deleteJourney() => _serial(() async {
    if (state.newerData) return;
    _stopTimer();
    await _store.clearLive();
    await _store.delete();
    state = state.copyWith(
      clearJourney: true,
      clearLive: true,
      clearInterrupted: true,
    );
  });

  /// Changes the daily target or how; today's target follows, earlier
  /// days keep theirs.
  Future<void> updateSettings({
    int? minutes,
    JourneyMode? mode,
    String? translationId,
    String? reciterId,
    JourneyReminderPref? reminder,
  }) => _serial(() async {
    final j = state.journey;
    if (j == null || state.newerData) return;
    final now = _now();
    final seconds = minutes == null ? null : journeyClampMinutes(minutes) * 60;
    var days = j.days;
    final today = journeyDayKey(now);
    if (seconds != null && days[today] != null) {
      final d = days[today]!;
      days = {
        ...days,
        today: JourneyDay(
          dayKey: d.dayKey,
          goalSeconds: seconds,
          readSeconds: d.readSeconds,
          listenSeconds: d.listenSeconds,
          alongSeconds: d.alongSeconds,
          mushafSeconds: d.mushafSeconds,
          sessions: d.sessions,
          ayahsConfirmed: d.ayahsConfirmed,
        ),
      };
    }
    final next = j.copyWith(
      days: days,
      config: j.config.copyWith(
        dailySeconds: seconds,
        mode: mode,
        translationId: translationId,
        reciterId: reciterId,
        reminder: reminder,
        updatedAt: now,
      ),
    );
    await _store.save(next);
    state = state.copyWith(journey: next);
  });

  Future<void> setPaused(bool paused) => _serial(() async {
    final j = state.journey;
    if (j == null || state.newerData) return;
    if (paused && state.live != null) {
      await _finishLocked(confirmCurrent: false);
    }
    final next = setJourneyPaused(state.journey!, paused, _now());
    await _store.save(next);
    state = state.copyWith(journey: next);
  });

  // ---- session ----------------------------------------------------------

  /// Starts a session at the journey's position. Refused when one is
  /// already running (no two at once), or the journey is paused, finished
  /// or unreadable. A finished journey never starts over by itself.
  Future<bool> start({
    JourneyMode? mode,
    JourneySessionSource source = JourneySessionSource.app,
    bool oneAyah = false,
  }) => _serial(() async {
    final j = state.journey;
    if (j == null || state.newerData) return false;
    if (state.live != null || state.interrupted != null) {
      state = state.copyWith(message: 'a session is already open');
      return false;
    }
    if (j.config.status != JourneyStatus.active) {
      state = state.copyWith(
        message: j.isCompleted ? 'journey complete' : 'journey paused',
      );
      return false;
    }
    final now = _now();
    final live = JourneyLiveSession(
      id: _uuid.v4(),
      ownerId: j.config.accountId,
      journeyId: j.config.id,
      mode: mode ?? j.config.mode,
      source: oneAyah ? JourneySessionSource.oneAyah : source,
      startedAt: now,
      startPosition: j.position,
      position: j.position,
      running: true,
      oneAyah: oneAyah,
      checkpointAt: now,
    );
    await _store.saveLive(live);
    final data = await _data();
    _openClock(data, live);
    _startTimer();
    state = state.copyWith(
      live: live,
      lastStep: describeJourneyRef(data, j.config.range, j.position),
      askingStillReading: false,
    );
    return true;
  });

  void _startTimer() {
    _checkpoint?.cancel();
    _checkpoint = Timer.periodic(journeyCheckpointEvery, (_) {
      unawaited(checkpoint());
    });
  }

  void _stopTimer() {
    _checkpoint?.cancel();
    _checkpoint = null;
  }

  /// A new counting clock for [live] (start, or reopening an interrupted
  /// session), with the quiet limit of the ayah on screen.
  void _openClock(QuranData data, JourneyLiveSession live) {
    final clock = JourneyActiveClock(mode: live.mode, now: _mono());
    clock.tags.addAll(live.tags);
    _clock = clock;
    _setQuietLimit(data, live);
    clock.update(_mono(), _activity.copyWith(sessionPaused: !live.running));
  }

  void _setQuietLimit(QuranData data, JourneyLiveSession live) {
    final clock = _clock;
    if (clock == null) return;
    final seconds = journeyAyahSeconds(
      data,
      data.indexOf(live.position),
      state.pace,
      journeyPaceKindOf(live.mode),
      reciterId: state.journey?.config.reciterId,
      translationAt: live.mode == JourneyMode.readTranslation
          ? ref.read(journeyTranslationLookupProvider)
          : null,
    );
    clock.quietLimitSeconds = journeyQuietLimit(
      seconds,
      base: ref.read(journeyQuietBaseProvider),
    );
  }

  /// Moves the counted active time into the session (by day).
  JourneyLiveSession _accrue(JourneyLiveSession live) {
    final clock = _clock;
    if (clock == null) return live;
    final whole = clock.take(_mono());
    var next = live;
    if (clock.tags.length != live.tags.length) {
      next = next.copyWith(tags: clock.tags.toList()..sort());
    }
    if (whole <= 0) return next;
    final split = journeySplitByDay(_now(), whole);
    final days = Map<String, int>.of(live.daySeconds);
    split.forEach((k, v) => days[k] = (days[k] ?? 0) + v);
    return next.copyWith(daySeconds: days, checkpointAt: _now());
  }

  Future<void> checkpoint() => _serial(() async {
    final live = state.live;
    if (live == null) return;
    final next = _accrue(live);
    await _store.saveLive(next);
    state = state.copyWith(
      live: next,
      askingStillReading: _clock?.asking ?? false,
    );
  });

  /// What the phone and the audio are doing now (app in front, screen,
  /// reader on screen, audio playing or buffering, a call). Time up to now
  /// is counted with the old state.
  void reportActivity(JourneyActivity Function(JourneyActivity) change) {
    final next = change(_activity);
    _activity = next;
    final clock = _clock;
    final live = state.live;
    if (clock == null || live == null) return;
    clock.update(_mono(), next.copyWith(sessionPaused: !live.running));
    if (clock.asking != state.askingStillReading) {
      state = state.copyWith(askingStillReading: clock.asking);
    }
  }

  /// The person touched the reader (a scroll, a tap): not quiet.
  void touch() {
    final clock = _clock;
    if (clock == null) return;
    clock.touch(_mono());
    if (state.askingStillReading) {
      state = state.copyWith(askingStillReading: false);
    }
  }

  /// The answer to "still reading?": yes keeps the quiet time, no drops it.
  void answerStillReading({required bool stillReading}) {
    final clock = _clock;
    if (clock == null) return;
    clock.answer(_mono(), stillReading: stillReading);
    state = state.copyWith(askingStillReading: false);
  }

  /// Checks the quiet limit now (the screen calls it every few seconds).
  void tick() {
    final clock = _clock;
    if (clock == null) return;
    clock.peek(_mono());
    if (clock.asking != state.askingStillReading) {
      state = state.copyWith(askingStillReading: clock.asking);
    }
  }

  Future<void> pause() => _serial(() async {
    final live = state.live;
    if (live == null || !live.running) return;
    final next = _accrue(live).copyWith(running: false);
    _clock?.update(_mono(), _activity.copyWith(sessionPaused: true));
    _stopTimer();
    await _store.saveLive(next);
    state = state.copyWith(live: next);
  });

  Future<void> resume() => _serial(() async {
    final live = state.live;
    if (live == null || live.running) return;
    final next = live.copyWith(running: true, checkpointAt: _now());
    if (_clock == null) {
      _openClock(await _data(), next);
    } else {
      _clock!.update(_mono(), _activity.copyWith(sessionPaused: false));
    }
    _startTimer();
    await _store.saveLive(next);
    state = state.copyWith(live: next);
  });

  /// Seconds of this session so far, the uncounted running part included.
  int liveSeconds() {
    final live = state.live;
    if (live == null) return 0;
    return live.seconds + (_clock?.peek(_mono()) ?? 0);
  }

  /// Today's target reached, this session included.
  bool targetReached() {
    final j = state.journey;
    if (j == null) return false;
    final now = _now();
    return journeySecondsLeftToday(j, now, liveSeconds: _todayLive(now)) == 0;
  }

  int _todayLive(DateTime now) {
    final live = state.live;
    if (live == null) return 0;
    final today = journeyDayKey(now);
    final running = liveSeconds() - live.seconds;
    return (live.daySeconds[today] ?? 0) + running;
  }

  /// The user goes on after the target (no more "target reached" asks).
  Future<void> extend() => _serial(() async {
    final live = state.live;
    if (live == null) return;
    final next = live.copyWith(extended: true);
    await _store.saveLive(next);
    state = state.copyWith(live: next);
  });

  /// The frontier: the first ayah of this session not confirmed yet.
  QuranRef? _frontier(QuranData data, JourneyLiveSession live) {
    final to = live.confirmedTo;
    if (to == null) return live.startPosition;
    final j = state.journey!;
    if (to == j.config.range.end) return null;
    return data.refAt(data.indexOf(to) + 1);
  }

  /// One ayah on. In the reading modes, leaving the ayah at the frontier
  /// confirms it as read; going over ayahs already behind (a look back)
  /// confirms nothing. Listening confirms through the audio (J3).
  Future<JourneyStep?> next() => _move(1);

  Future<JourneyStep?> previous() => _move(-1);

  Future<JourneyStep?> _move(int by) => _serial(() async {
    final live = state.live;
    final j = state.journey;
    if (live == null || j == null) return null;
    final data = await _data();
    var updated = live;
    if (by > 0 &&
        (live.mode == JourneyMode.read ||
            live.mode == JourneyMode.readTranslation) &&
        live.position == _frontier(data, live)) {
      updated = updated.copyWith(confirmedTo: live.position);
    }
    final step = journeyStep(data, j.config.range, live.position, by);
    _clock?.touch(_mono());
    if (_navigation.record(_mono())) _clock?.tags.add('rapid');
    updated = _accrue(updated).copyWith(position: step.ref);
    _setQuietLimit(data, updated);
    await _store.saveLive(updated);
    state = state.copyWith(
      live: updated,
      lastStep: step,
      askingStillReading: false,
    );
    return step;
  });

  /// Confirms up to [to] (inclusive) when it continues the frontier: the
  /// audio of an ayah heard to its end (J3), or "I read this one".
  Future<bool> confirmTo(QuranRef to) => _serial(() async {
    final live = state.live;
    final j = state.journey;
    if (live == null || j == null) return false;
    final data = await _data();
    final frontier = _frontier(data, live);
    if (frontier == null || to.compareTo(frontier) < 0) return false;
    if (!inJourneyRange(data, j.config.range, to)) return false;
    final updated = _accrue(live).copyWith(confirmedTo: to);
    await _store.saveLive(updated);
    state = state.copyWith(live: updated);
    return true;
  });

  /// Confirms exactly the next unconfirmed ayah (J3: an ayah heard to its
  /// end). Ayahs after a skipped one never count, so a jump ahead leaves
  /// the place where it was.
  Future<bool> confirmNext(QuranRef ref) => _serial(() async {
    final live = state.live;
    if (live == null || state.journey == null) return false;
    final data = await _data();
    if (_frontier(data, live) != ref) return false;
    final updated = _accrue(live).copyWith(confirmedTo: ref, position: ref);
    await _store.saveLive(updated);
    state = state.copyWith(live: updated);
    return true;
  });

  /// An ayah's recitation heard whole: teaches the reciter's pace (J3).
  Future<void> learnRecitation(String reciterId, int words, double seconds) =>
      _serial(() async {
        final next = state.pace.learnRecitation(reciterId, words, seconds);
        if (identical(next, state.pace)) return;
        await _store.savePace(next);
        state = state.copyWith(pace: next);
      });

  /// Ends the session: its time counts, the confirmed ayahs count, the
  /// position moves to the first unconfirmed one. [confirmCurrent] also
  /// confirms the ayah on screen (the user finished it). Without it the
  /// ayah stays as tomorrow's start ("continue tomorrow").
  Future<JourneyCommitResult?> finish({bool confirmCurrent = false}) =>
      _serial(() => _finishLocked(confirmCurrent: confirmCurrent));

  Future<JourneyCommitResult?> _finishLocked({
    required bool confirmCurrent,
  }) async {
    var live = state.live;
    final j = state.journey;
    if (live == null || j == null) return null;
    final data = await _data();
    live = _accrue(live);
    if ((confirmCurrent || live.oneAyah) &&
        live.position == _frontier(data, live)) {
      live = live.copyWith(confirmedTo: live.position);
    }
    _stopTimer();
    _clock = null;
    // Save the final live first: a crash between the two writes then
    // recovers to the same commit, and the commit's id stops it counting
    // twice.
    await _store.saveLive(live.copyWith(running: false));
    final result = commitJourneySession(
      data,
      j,
      _commitOf(live, JourneySessionOutcome.finished),
    );
    await _store.save(result.state);
    await _store.clearLive();
    final pace = await _learnPace(data, live, result);
    state = state.copyWith(
      journey: result.state,
      clearLive: true,
      pace: pace,
      askingStillReading: false,
    );
    return result;
  }

  /// Leaves without counting anything (kept in the history as abandoned).
  Future<void> abandon() => _serial(() async {
    final live = state.live;
    final j = state.journey;
    if (live == null || j == null) return;
    final data = await _data();
    final ended = _accrue(live);
    _stopTimer();
    _clock = null;
    final result = commitJourneySession(
      data,
      j,
      _commitOf(ended, JourneySessionOutcome.abandoned, credited: false),
    );
    await _store.save(result.state);
    await _store.clearLive();
    state = state.copyWith(journey: result.state, clearLive: true);
  });

  /// Counts an interrupted session as it was at its last checkpoint.
  Future<void> recoverInterrupted() => _serial(() async {
    final live = state.interrupted;
    final j = state.journey;
    if (live == null || j == null) return;
    final data = await _data();
    final next = await _commitLive(
      data,
      j,
      live,
      JourneySessionOutcome.recovered,
    );
    await _store.clearLive();
    state = state.copyWith(journey: next, clearInterrupted: true);
  });

  /// Opens an interrupted session again, paused, where it was.
  Future<void> continueInterrupted() => _serial(() async {
    final live = state.interrupted;
    if (live == null) return;
    final next = live.copyWith(
      running: false,
      tags: {...live.tags, 'interrupted'}.toList()..sort(),
    );
    await _store.saveLive(next);
    _openClock(await _data(), next);
    state = state.copyWith(live: next, clearInterrupted: true);
  });

  /// Learns the person's pace from a finished session when its timing
  /// can be trusted (J2); untouched otherwise.
  Future<JourneyPaceModel> _learnPace(
    QuranData data,
    JourneyLiveSession live,
    JourneyCommitResult result,
  ) async {
    final to = live.confirmedTo;
    if (result.alreadyCounted || to == null) return state.pace;
    final first = data.indexOf(live.startPosition);
    final last = data.indexOf(to);
    if (last < first) return state.pace;
    final lookup = live.mode == JourneyMode.readTranslation
        ? ref.read(journeyTranslationLookupProvider)
        : null;
    var translationWords = 0;
    if (lookup != null) {
      for (var i = first; i <= last; i++) {
        translationWords += journeyTranslationWords(lookup(i));
      }
    }
    final sample = JourneyPaceSample(
      kind: journeyPaceKindOf(live.mode),
      seconds: live.seconds,
      arabicWords: quranWordsBetween(data, first, last),
      translationWords: translationWords,
      ayahs: last - first + 1,
      tags: live.tags,
    );
    final next = state.pace.learn(sample);
    if (!identical(next, state.pace)) await _store.savePace(next);
    return next;
  }

  Future<JourneyState> _commitLive(
    QuranData data,
    JourneyState j,
    JourneyLiveSession live,
    JourneySessionOutcome outcome,
  ) async {
    final result = commitJourneySession(data, j, _commitOf(live, outcome));
    await _store.save(result.state);
    return result.state;
  }

  JourneyCommit _commitOf(
    JourneyLiveSession live,
    JourneySessionOutcome outcome, {
    bool credited = true,
  }) => JourneyCommit(
    sessionId: live.id,
    mode: live.mode,
    source: live.source,
    outcome: outcome,
    startedAt: live.startedAt,
    endedAt: outcome == JourneySessionOutcome.recovered
        ? live.checkpointAt ?? live.startedAt
        : _now(),
    daySeconds: live.daySeconds,
    confirmFrom: live.confirmedTo == null ? null : live.startPosition,
    confirmTo: live.confirmedTo,
    credited: credited,
  );

  /// Time with the printed mushaf, in the user's own words. Ayahs count
  /// only with a range the user confirms; the position moves only when
  /// that range continues it.
  Future<JourneyCommitResult?> addMushafSession({
    required int minutes,
    DateTime? date,
    QuranRange? range,
    bool confirmRange = false,
  }) => _serial(() async {
    final j = state.journey;
    if (j == null || state.newerData) return null;
    final data = await _data();
    final now = _now();
    final commit = journeyMushafEntry(
      id: _uuid.v4(),
      date: date ?? now,
      minutes: minutes,
      range: range,
      confirmRange: confirmRange,
      now: now,
    );
    final result = commitJourneySession(data, j, commit);
    await _store.save(result.state);
    state = state.copyWith(journey: result.state);
    return result;
  });
}
