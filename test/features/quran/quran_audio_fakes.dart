import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_library.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';

/// Shared fakes and helpers for the Quran audio tests (no phone, no
/// network, no audio_service).

final QuranData quran = buildQuranData((
  text: File(quranTextAsset).readAsStringSync(),
  metadata: File(quranMetadataAsset).readAsStringSync(),
));

QuranAudioPlan plan(
  int s1,
  int a1,
  int s2,
  int a2, {
  String reciter = 'alafasy',
  QuranAudioQuality q = QuranAudioQuality.kbps64,
}) => planQuranAudio(
  data: quran,
  start: QuranRef(s1, a1),
  end: QuranRef(s2, a2),
  reciterId: reciter,
  quality: q,
);

List<String> urls(QuranAudioPlan p, [int candidate = 0]) => [
  for (final c in p.clips) c.candidates[candidate].url.toString(),
];

/// An engine that records what the controller asks for and lets the test
/// play the player's part (index changes, end, errors).
class FakeEngine implements QuranAudioEngine {
  final index = StreamController<int?>.broadcast(sync: true);
  final processing = StreamController<QuranEngineProcessing>.broadcast(
    sync: true,
  );
  final playing = StreamController<bool>.broadcast(sync: true);
  final positions = StreamController<Duration>.broadcast(sync: true);
  final durations = StreamController<Duration?>.broadcast(sync: true);
  final errors = StreamController<({int? index, String message})>.broadcast(
    sync: true,
  );

  final loads = <({List<QuranEngineItem> items, int at, Duration pos})>[];
  final calls = <String>[];
  Duration pos = Duration.zero;

  /// Makes the next load throw, as just_audio does when the first item
  /// can't be opened.
  Object? failNextLoad;

  List<String> get lastUrls => [
    for (final i in loads.last.items) i.url.toString(),
  ];

  @override
  Stream<int?> get currentIndexStream => index.stream;
  @override
  Stream<QuranEngineProcessing> get processingStream => processing.stream;
  @override
  Stream<bool> get playingStream => playing.stream;
  @override
  Stream<Duration> get positionStream => positions.stream;
  @override
  Stream<Duration?> get durationStream => durations.stream;
  @override
  Stream<({int? index, String message})> get errorStream => errors.stream;
  @override
  Duration get position => pos;

  @override
  Future<void> load(
    List<QuranEngineItem> items, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  }) async {
    loads.add((items: items, at: initialIndex, pos: initialPosition));
    calls.add('load@$initialIndex');
    processing.add(QuranEngineProcessing.loading);
    final fail = failNextLoad;
    if (fail != null) {
      failNextLoad = null;
      processing.add(QuranEngineProcessing.idle);
      throw fail;
    }
    index.add(initialIndex);
    processing.add(QuranEngineProcessing.ready);
  }

  @override
  Future<void> play() async {
    calls.add('play');
    playing.add(true);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    playing.add(false);
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    playing.add(false);
    processing.add(QuranEngineProcessing.idle);
  }

  @override
  Future<void> seekToItem(int i) async {
    calls.add('seek@$i');
    index.add(i);
  }

  double volume = 1;

  @override
  Future<void> seek(Duration position) async {
    calls.add('seek ${position.inSeconds}s');
    pos = position;
  }

  @override
  Future<void> setVolume(double v) async {
    calls.add('volume $v');
    volume = v;
  }

  double speed = 1;

  @override
  Future<void> setSpeed(double v) async => speed = v;

  /// Pauses loaded as silence (Phase 4).
  final gaps = <Duration>[];
  bool gapSupport = true;

  @override
  bool get supportsGap => gapSupport;

  @override
  Future<void> loadGap(Duration duration) async {
    gaps.add(duration);
    calls.add('gap ${duration.inMilliseconds}ms');
    processing.add(QuranEngineProcessing.loading);
    index.add(0);
    processing.add(QuranEngineProcessing.ready);
  }

  /// The player reaches the end of what it holds.
  void complete() => processing.add(QuranEngineProcessing.completed);

  @override
  Future<void> dispose() async => calls.add('dispose');
}

/// The shared player for widget tests, without audio_service.
class FakeHost implements QuranAudioHost {
  FakeHost(this.engine, {QuranAudioSessionStore? store})
    : store = store ?? QuranAudioSessionStore();

  final FakeEngine engine;
  QuranAudioController? _controller;
  VoidCallback? tap;
  int obtained = 0;

  @override
  final QuranAudioSessionStore store;

  @override
  QuranAudioController? get current => _controller;

  @override
  set onNotificationTap(VoidCallback? callback) => tap = callback;

  @override
  Future<QuranAudioController> obtain(QuranAudioLabels labels) async {
    obtained++;
    final c = _controller ??= QuranAudioController(engine);
    controller.value = c;
    return c;
  }

  final controller = ValueNotifier<QuranAudioController?>(null);

  @override
  ValueListenable<QuranAudioController?> get controllerListenable => controller;
}

/// Widget tests have no phone folders: the audio pages stream as before
/// and the download panel says the store is not there.
final noAudioFiles = quranAudioLibraryProvider.overrideWith(
  (ref) => throw StateError('no phone storage in widget tests'),
);

/// Timers on a clock the test moves (Phase 4 and the audio UI tests).
class FakeTimers {
  DateTime now = DateTime(2026, 12, 22, 8);
  final timers = <_FakeTimer>[];

  Timer call(Duration after, void Function() callback) {
    final t = _FakeTimer(now.add(after), callback);
    timers.add(t);
    return t;
  }

  /// Moves the clock and fires what is due.
  void elapse(Duration d) {
    now = now.add(d);
    for (final t in [...timers]) {
      if (t.isActive && !t.at.isAfter(now)) {
        t.fire();
      }
    }
  }

  int get active => timers.where((t) => t.isActive).length;
}

class _FakeTimer implements Timer {
  _FakeTimer(this.at, this.callback);

  final DateTime at;
  final void Function() callback;
  bool _active = true;

  void fire() {
    if (!_active) return;
    _active = false;
    callback();
  }

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;
}
