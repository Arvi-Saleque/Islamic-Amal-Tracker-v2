import 'dart:async';
import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/app_number_formatter.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_models.dart';
import '../domain/surah_names.dart';
import 'quran_audio_player.dart';

/// Quran audio, Phase 1 (docs/notes/quran-audio-phase1.md): one shared
/// player that keeps playing with the screen off or the app in the
/// background, shows a media notification and lock screen controls, pauses
/// for calls, alarms and unplugged headphones (and never starts again by
/// itself), and remembers the last session for a manual resume.
///
/// Nothing here starts at app launch: the service is set up the first time
/// the listener presses play. Listening is not logged anywhere (no reading
/// log, stats, streaks, points or amal data).

/// The last thing played, kept on this phone only, apart from every other
/// setting. Used for "চালিয়ে যান"; never played by itself.
class QuranAudioSession {
  const QuranAudioSession({
    required this.start,
    required this.end,
    required this.reciterId,
    required this.quality,
    required this.ref,
    required this.isBismillah,
    required this.position,
    required this.finished,
    required this.savedAt,
  });

  final QuranRef start;
  final QuranRef end;
  final String reciterId;
  final QuranAudioQuality quality;

  /// The clip that was playing (its ayah, or that surah's bismillah).
  final QuranRef ref;
  final bool isBismillah;
  final Duration position;

  /// The range played to its end.
  final bool finished;
  final DateTime savedAt;

  int get surah => start.surah;

  Map<String, Object?> toJson() => {
    'v': 1,
    'from': [start.surah, start.ayah],
    'to': [end.surah, end.ayah],
    'reciter': reciterId,
    'kbps': quality.kbps,
    'at': [ref.surah, ref.ayah],
    'bismillah': isBismillah,
    'ms': position.inMilliseconds,
    'finished': finished,
    'saved': savedAt.toUtc().toIso8601String(),
  };

  static QuranAudioSession? fromJson(Object? json) {
    if (json is! Map) return null;
    try {
      QuranRef ref(Object? v) {
        final l = v! as List;
        return QuranRef((l[0] as num).toInt(), (l[1] as num).toInt());
      }

      final kbps = (json['kbps'] as num).toInt();
      return QuranAudioSession(
        start: ref(json['from']),
        end: ref(json['to']),
        reciterId: json['reciter']! as String,
        quality: QuranAudioQuality.values.firstWhere(
          (q) => q.kbps == kbps,
          orElse: () => QuranAudioQuality.kbps64,
        ),
        ref: ref(json['at']),
        isBismillah: json['bismillah'] == true,
        position: Duration(milliseconds: (json['ms'] as num?)?.toInt() ?? 0),
        finished: json['finished'] == true,
        savedAt:
            DateTime.tryParse(json['saved'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
    } catch (_) {
      return null;
    }
  }

  /// Where to start [plan] again: the saved clip and position, or the start
  /// when the range was finished or the clip is no longer in it.
  ({int clip, Duration position}) resumePoint(QuranAudioPlan plan) {
    if (finished) return (clip: 0, position: Duration.zero);
    for (var i = 0; i < plan.clips.length; i++) {
      final c = plan.clips[i];
      if (c.ref == ref && c.isBismillah == isBismillah) {
        return (clip: i, position: position);
      }
    }
    // Stopped on a bismillah that is now turned off: start at its ayah.
    if (isBismillah) {
      for (var i = 0; i < plan.clips.length; i++) {
        if (plan.clips[i].ref == ref) {
          return (clip: i, position: Duration.zero);
        }
      }
    }
    return (clip: 0, position: Duration.zero);
  }
}

class QuranAudioSessionStore {
  QuranAudioSessionStore([Future<SharedPreferences> Function()? prefs])
    : _prefs = prefs ?? SharedPreferences.getInstance;

  static const key = 'quran_audio_last_session_v1';

  final Future<SharedPreferences> Function() _prefs;

  Future<QuranAudioSession?> load() async {
    final raw = (await _prefs()).getString(key);
    if (raw == null) return null;
    try {
      return QuranAudioSession.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> save(QuranAudioSession session) async =>
      (await _prefs()).setString(key, jsonEncode(session.toJson()));

  Future<void> clear() async => (await _prefs()).remove(key);
}

/// Words for the notification, made without a BuildContext (the handler
/// lives on after the screen closes).
class QuranAudioLabels {
  const QuranAudioLabels({required this.bangla});

  final bool bangla;

  String _n(Object v) =>
      AppNumberFormatter.localizeDigits('$v', bangla ? 'bn' : 'en');

  String surah(int s) => bangla ? surahNameBn(s) : surahNameEn(s);

  String reciter(String id) {
    final r = quranReciterById(id);
    if (r == null) return id;
    return bangla ? r.nameBn : r.nameEn;
  }

  /// "সূরা আল-বাকারা, আয়াত ৩২" or "বিসমিল্লাহ · সূরা আল-ইখলাস".
  String clip(QuranAudioClip c) {
    if (c.isBismillah) {
      return bangla
          ? 'বিসমিল্লাহ · সূরা ${surah(c.ref.surah)}'
          : 'Bismillah · Surah ${surah(c.ref.surah)}';
    }
    return bangla
        ? 'সূরা ${surah(c.ref.surah)}, আয়াত ${_n(c.ref.ayah)}'
        : 'Surah ${surah(c.ref.surah)}, ayah ${c.ref.ayah}';
  }

  /// "বাকারা ৩০–৪০", across surahs "২:২৮৫ – ৩:৫".
  String range(QuranRange r) {
    if (r.isOneSurah) {
      final a = r.isSingleAyah
          ? _n(r.start.ayah)
          : '${_n(r.start.ayah)}–${_n(r.end.ayah)}';
      return '${surah(r.start.surah)} $a';
    }
    return '${_n('${r.start.surah}:${r.start.ayah}')} – '
        '${_n('${r.end.surah}:${r.end.ayah}')}';
  }

  /// "আয়াত ৩/১১" across the range; the bismillah is not an ayah.
  String step(QuranAudioPlan plan, int index) {
    final n = plan.ayahNumberAt(index);
    if (n == null) return bangla ? 'বিসমিল্লাহ' : 'Bismillah';
    return bangla
        ? 'আয়াত ${_n(n)}/${_n(plan.ayahCount)}'
        : 'ayah $n/${plan.ayahCount}';
  }

  /// For a playlist: "ঘুমানোর আগে · অংশ ২/৭ · আয়াত ১/১"; the step is
  /// counted inside the entry playing.
  String playlist(QuranAudioPlan plan, int index) {
    final queue = plan.queue!;
    if (queue.entries.isEmpty) return queue.name;
    final e = queue.entryAt(index);
    final entry = queue.entries[e];
    var n = 0;
    final bismillah = plan.clips[index].isBismillah;
    for (var i = entry.firstClip; i <= index; i++) {
      if (!plan.clips[i].isBismillah) n++;
    }
    // A collection or bookmarks played directly show only what kind they
    // are, never the collection's name.
    final title = switch (queue.source) {
      QuranAudioQueueSource.playlist => queue.name,
      QuranAudioQueueSource.collection => bangla ? 'কালেকশন' : 'Collection',
      QuranAudioQueueSource.bookmarks => bangla ? 'বুকমার্ক' : 'Bookmarks',
    };
    final part = bangla
        ? 'অংশ ${_n(e + 1)}/${_n(queue.entries.length)}'
        : 'item ${e + 1}/${queue.entries.length}';
    final ayah = bismillah
        ? (bangla ? 'বিসমিল্লাহ' : 'Bismillah')
        : (bangla
              ? 'আয়াত ${_n(n)}/${_n(entry.ayahCount)}'
              : 'ayah $n/${entry.ayahCount}');
    return '$title · $part · $ayah';
  }

  String get channelName => bangla ? 'কুরআন তিলাওয়াত' : 'Quran recitation';
}

/// The play button of the media notification. audio_service sends the
/// standard play button as a hidden key code (KEYCODE_MUTE); on the
/// owner's OnePlus/OPPO lock screen that press never reached the app (pause,
/// next and previous did). This one sends the ordinary play/pause key,
/// which arrives as [BaseAudioHandler.click] and plays (phone test
/// 2026-12-22).
const quranPlayControl = MediaControl(
  androidIcon: 'drawable/audio_service_play_arrow',
  label: 'Play',
  action: MediaAction.playPause,
);

/// Connects the range player to Android's media session: the notification,
/// the lock screen and headset buttons. One handler, one player, for the
/// whole app.
class QuranAudioHandler extends BaseAudioHandler with SeekHandler {
  QuranAudioHandler(
    this.controller, {
    required this.labels,
    QuranAudioSessionStore? store,
    Duration saveEvery = const Duration(seconds: 5),
    this.idleTimeout = const Duration(minutes: 15),
  }) : _store = store ?? QuranAudioSessionStore(),
       _saveEvery = saveEvery {
    controller.addListener(_sync);
  }

  /// A pause, the end of the range or an error that lasts this long ends
  /// the service and its notification (the session stays saved).
  final Duration idleTimeout;
  Timer? _idle;

  void _watchIdle(QuranAudioState s) {
    final waiting =
        s.status == QuranAudioStatus.paused ||
        s.status == QuranAudioStatus.ended ||
        s.status == QuranAudioStatus.error;
    if (!waiting) {
      _idle?.cancel();
      _idle = null;
      return;
    }
    _idle ??= Timer(idleTimeout, () {
      _idle = null;
      final st = controller.value.status;
      if (st == QuranAudioStatus.paused ||
          st == QuranAudioStatus.ended ||
          st == QuranAudioStatus.error) {
        controller.note('idle ${idleTimeout.inMinutes} min: service ended');
        unawaited(stop());
      }
    });
  }

  final QuranAudioController controller;
  QuranAudioLabels labels;

  /// Daily Quran Journey J0 (prototype C, developer page only): a picture
  /// of the ayah being recited for the lock screen's media card. Null =
  /// none, as before.
  QuranMediaArtwork? get artwork => _artwork;
  QuranMediaArtwork? _artwork;
  set artwork(QuranMediaArtwork? value) {
    _artwork?.onReady = null;
    _artwork = value;
    value?.onReady = _sync;
    _sync();
  }

  /// Daily Quran Journey J3: the media card's second line while the
  /// journey's own range plays ("আজকের কুরআন · ২ মিনিট বাকি"). Any other
  /// playback keeps its usual line.
  ({QuranRange range, String reciterId, String text})? _journeyAlbum;

  void setJourneyAlbum(QuranAudioPlan? plan, String? text) {
    final range = plan?.range;
    _journeyAlbum = plan == null || range == null || text == null
        ? null
        : (range: range, reciterId: plan.reciterId, text: text);
    _sync();
  }

  String? _journeyAlbumFor(QuranAudioPlan plan) {
    final j = _journeyAlbum;
    if (j == null || plan.isPlaylist) return null;
    return plan.range == j.range && plan.reciterId == j.reciterId
        ? j.text
        : null;
  }

  final QuranAudioSessionStore _store;
  final Duration _saveEvery;

  Object? _sentKey;
  DateTime _sentAt = DateTime.fromMillisecondsSinceEpoch(0);
  Duration _sentPosition = Duration.zero;
  bool _sentPlaying = false;

  QuranAudioStatus? _lastStatus;
  int? _lastIndex;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);

  void _sync() {
    final s = controller.value;
    _watchIdle(s);
    final plan = s.plan;
    final clip = s.clip;
    if (plan != null && clip != null) {
      final title = labels.clip(clip);
      final journeyAlbum = _journeyAlbumFor(plan);
      final album =
          journeyAlbum ??
          (plan.isPlaylist
              ? labels.playlist(plan, s.index)
              : '${labels.range(plan.range!)} · ${labels.step(plan, s.index)}');
      final artist = labels.reciter(plan.reciterId);
      final art = clip.isBismillah ? null : _artwork?.uriFor(clip.ref);
      final item = mediaItem.value;
      if (item == null ||
          item.title != title ||
          item.album != album ||
          item.artist != artist ||
          item.duration != s.duration ||
          item.artUri != art) {
        mediaItem.add(
          MediaItem(
            id: '${plan.reciterId}/${plan.quality.kbps}/$clip',
            title: title,
            album: album,
            artist: artist,
            duration: s.duration,
            artUri: art,
          ),
        );
      }
    }

    final playing =
        s.status == QuranAudioStatus.playing ||
        s.status == QuranAudioStatus.buffering;
    // Android works the position out itself while playing, so the state is
    // sent only when something the system shows changes (play/pause, ayah,
    // length, buttons), when the position jumps, or every few seconds; not
    // on every position tick.
    final now = DateTime.now();
    final key = (s.status, s.index, s.duration, playing);
    final expected = _sentPlaying
        ? _sentPosition + now.difference(_sentAt)
        : _sentPosition;
    final jumped = (s.position - expected).abs() > const Duration(seconds: 2);
    if (key == _sentKey &&
        !jumped &&
        now.difference(_sentAt) < const Duration(seconds: 5)) {
      _maybeSave(s);
      return;
    }
    _sentKey = key;
    _sentAt = now;
    _sentPosition = s.position;
    _sentPlaying = playing;

    final processing = switch (s.status) {
      QuranAudioStatus.idle => AudioProcessingState.idle,
      QuranAudioStatus.loading => AudioProcessingState.loading,
      QuranAudioStatus.buffering => AudioProcessingState.buffering,
      QuranAudioStatus.playing ||
      QuranAudioStatus.paused => AudioProcessingState.ready,
      QuranAudioStatus.ended => AudioProcessingState.completed,
      QuranAudioStatus.error => AudioProcessingState.error,
    };
    playbackState.add(
      playbackState.value.copyWith(
        controls: s.status == QuranAudioStatus.idle
            ? const []
            : [
                MediaControl.skipToPrevious,
                if (playing) MediaControl.pause else quranPlayControl,
                MediaControl.skipToNext,
                MediaControl.stop,
              ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: processing,
        playing: playing,
        updatePosition: s.position,
        bufferedPosition: s.position,
        speed: 1,
        queueIndex: s.index,
        errorMessage: s.status == QuranAudioStatus.error
            ? s.errorMessage
            : null,
      ),
    );

    _maybeSave(s);
  }

  void _maybeSave(QuranAudioState s) {
    final plan = s.plan;
    final clip = s.clip;
    if (plan == null || clip == null || plan.range == null) return;
    if (s.status == QuranAudioStatus.idle ||
        s.status == QuranAudioStatus.loading) {
      _lastStatus = s.status;
      return;
    }
    final now = DateTime.now();
    final changed = s.status != _lastStatus || s.index != _lastIndex;
    if (!changed && now.difference(_lastSave) < _saveEvery) return;
    _lastStatus = s.status;
    _lastIndex = s.index;
    _lastSave = now;
    unawaited(
      _store.save(
        QuranAudioSession(
          start: plan.range!.start,
          end: plan.range!.end,
          reciterId: plan.reciterId,
          quality: plan.quality,
          ref: clip.ref,
          isBismillah: clip.isBismillah,
          position: s.position,
          finished: s.status == QuranAudioStatus.ended,
          savedAt: now,
        ),
      ),
    );
  }

  @override
  Future<void> play() async {
    controller.note('system: play');
    final st = controller.value.status;
    if (st == QuranAudioStatus.playing || st == QuranAudioStatus.buffering) {
      return;
    }
    await controller.playPause();
  }

  @override
  Future<void> pause() async {
    controller.note('system: pause');
    final st = controller.value.status;
    if (st == QuranAudioStatus.playing || st == QuranAudioStatus.buffering) {
      await controller.playPause();
    }
  }

  /// Headset buttons and the notification's play button.
  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    controller.note('system: click ${button.name}');
    switch (button) {
      case MediaButton.media:
        final st = controller.value.status;
        if (st == QuranAudioStatus.playing ||
            st == QuranAudioStatus.buffering) {
          await pause();
        } else {
          await play();
        }
      case MediaButton.next:
        await skipToNext();
      case MediaButton.previous:
        await skipToPrevious();
    }
  }

  @override
  Future<void> skipToNext() async {
    controller.note('system: next');
    await controller.next();
  }

  @override
  Future<void> skipToPrevious() async {
    controller.note('system: previous');
    await controller.previous();
  }

  @override
  Future<void> seek(Duration position) async {
    controller.note('system: seek ${position.inSeconds}s');
    await controller.seek(position);
  }

  @override
  Future<void> stop() async {
    controller.note('system: stop');
    await controller.stop();
    await super.stop();
  }

  /// The app was swiped away: keep playing if playing, else end the
  /// service so the notification goes away.
  @override
  Future<void> onTaskRemoved() async {
    final st = controller.value.status;
    if (st != QuranAudioStatus.playing && st != QuranAudioStatus.buffering) {
      await stop();
    }
  }
}

/// A picture for the media card of the ayah being recited (Daily Quran
/// Journey J0); [uriFor] returns null until it is ready and then calls
/// [onReady].
abstract class QuranMediaArtwork {
  Uri? uriFor(QuranRef ref);
  VoidCallback? onReady;
}

/// What the Quran audio screens use; tests replace it.
abstract class QuranAudioHost {
  /// The shared player, set up on first use (never at app launch).
  Future<QuranAudioController> obtain(QuranAudioLabels labels);

  /// The shared player if it already exists (playback still going on).
  QuranAudioController? get current;

  QuranAudioSessionStore get store;

  /// Called when the media notification is tapped.
  set onNotificationTap(VoidCallback? callback);

  /// The shared player once it exists (the mini player shows from it).
  ValueListenable<QuranAudioController?> get controllerListenable;
}

class BackgroundQuranAudioHost implements QuranAudioHost {
  BackgroundQuranAudioHost._();

  static final instance = BackgroundQuranAudioHost._();

  QuranAudioHandler? _handler;
  Future<QuranAudioHandler>? _starting;
  VoidCallback? _onTap;

  @override
  final QuranAudioSessionStore store = QuranAudioSessionStore();

  @override
  QuranAudioController? get current => _handler?.controller;

  /// J0 prototype C: the ayah picture for the media card (developer page).
  /// Kept until the handler exists.
  QuranMediaArtwork? _artwork;
  set artwork(QuranMediaArtwork? value) {
    _artwork = value;
    _handler?.artwork = value;
  }

  /// J3: the journey's line on the media card (see the handler's).
  void setJourneyAlbum(QuranAudioPlan? plan, String? text) {
    _journeyAlbumPlan = plan;
    _journeyAlbumText = text;
    _handler?.setJourneyAlbum(plan, text);
  }

  QuranAudioPlan? _journeyAlbumPlan;
  String? _journeyAlbumText;

  final _controller = ValueNotifier<QuranAudioController?>(null);

  @override
  ValueListenable<QuranAudioController?> get controllerListenable =>
      _controller;

  @override
  set onNotificationTap(VoidCallback? callback) => _onTap = callback;

  @override
  Future<QuranAudioController> obtain(QuranAudioLabels labels) async {
    final h = _handler ?? await (_starting ??= _start(labels));
    h.labels = labels;
    return h.controller;
  }

  Future<QuranAudioHandler> _start(QuranAudioLabels labels) async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    final controller = QuranAudioController(JustAudioQuranEngine());
    session.interruptionEventStream.listen((e) {
      final duck = e.type == AudioInterruptionType.duck;
      unawaited(
        controller.onInterruption(
          e.begin
              ? (duck
                    ? QuranInterruption.duckBegin
                    : QuranInterruption.pauseBegin)
              : (duck ? QuranInterruption.duckEnd : QuranInterruption.pauseEnd),
        ),
      );
    });
    session.becomingNoisyEventStream.listen(
      (_) =>
          unawaited(controller.onInterruption(QuranInterruption.becomingNoisy)),
    );
    final handler = await AudioService.init(
      builder: () =>
          QuranAudioHandler(controller, labels: labels, store: store),
      config: AudioServiceConfig(
        androidNotificationChannelId: 'com.amaltracker.app.quran_audio',
        androidNotificationChannelName: labels.channelName,
        androidNotificationIcon: 'drawable/ic_stat_notification',
        androidShowNotificationBadge: false,
        // Stays a foreground service while paused too. With true, Android
        // 12+ (and phones like OnePlus/OPPO that freeze background apps)
        // stopped the app on pause, so play/next/previous on the lock
        // screen did nothing after a pause (phone test 2026-12-21). Stop
        // (in the app, the expanded media card, or swiping the app away
        // while paused) ends the service and its notification.
        androidStopForegroundOnPause: false,
      ),
    );
    AudioService.notificationClicked.listen((clicked) {
      if (clicked) _onTap?.call();
    });
    _handler = handler;
    handler.artwork = _artwork;
    handler.setJourneyAlbum(_journeyAlbumPlan, _journeyAlbumText);
    _controller.value = handler.controller;
    return handler;
  }
}

final quranAudioHostProvider = Provider<QuranAudioHost>(
  (ref) => BackgroundQuranAudioHost.instance,
);
