import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran/data/quran_audio_library.dart';
import '../../quran/data/quran_audio_player.dart';
import '../../quran/data/quran_audio_prefs.dart';
import '../../quran/data/quran_audio_service.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/domain/quran_audio.dart';
import '../../quran/domain/quran_audio_files.dart';
import '../../quran/domain/quran_models.dart';
import '../../reminders/data/quran_ayah_reminder_notifications.dart';
import 'quran_lock_bridge.dart';

/// Answers "listen" from the lock-screen reader and the journey
/// notification (J0): recitation from [from] on the one shared player,
/// with the listener's reciter and quality, the phone's own files first,
/// up to [end] (else the end of the surah). Never a second player.
Future<void> startQuranLockListen(
  ProviderContainer container,
  QuranRef from,
  QuranRef? end, {
  required bool bangla,
  QuranLockBridge? bridge,
}) async {
  try {
    final data = await container.read(quranDataProvider.future);
    final start = data.clamp(from);
    var last = end == null ? null : data.clamp(end);
    final surahEnd = quranSurahRange(data, start.surah).end;
    if (last == null || last.compareTo(start) < 0) last = surahEnd;
    final choice = await container.read(quranAudioChoiceStoreProvider).load();
    final plan = planQuranAudio(
      data: data,
      start: start,
      end: last,
      reciterId: choice.reciterId,
      quality: choice.quality,
    );
    if (!plan.isValid) return;
    final at = plan.clips.indexWhere((c) => !c.isBismillah && c.ref == start);
    final host = container.read(quranAudioHostProvider);
    final controller = await host.obtain(QuranAudioLabels(bangla: bangla));
    var resolved = plan;
    try {
      final lib = await container.read(quranAudioLibraryProvider.future);
      resolved = (await lib.resolve(plan)).plan;
    } on Object {
      resolved = plan;
    }
    controller.note('lock screen listen $start');
    await controller.start(resolved, fromClip: at < 0 ? 0 : at);
    if (bridge != null) _lockAudio.follow(bridge, controller, resolved);
  } on Object catch (e) {
    debugPrint('quran lock listen failed: $e');
  }
}

final _lockAudio = _QuranLockAudio();

/// The recitation the lock screen started: the reader is told whether it
/// plays and which ayah, until something else takes the player.
class _QuranLockAudio {
  QuranAudioController? _controller;
  QuranAudioPlan? _plan;
  QuranLockBridge? _bridge;
  ({bool playing, QuranRef? ref})? _sent;

  void follow(
    QuranLockBridge bridge,
    QuranAudioController controller,
    QuranAudioPlan plan,
  ) {
    _stop();
    _bridge = bridge;
    _controller = controller;
    _plan = plan;
    controller.addListener(_changed);
    _changed();
  }

  bool get active {
    final c = _controller;
    final mine = _plan;
    final now = c?.value.plan;
    return mine != null &&
        now != null &&
        !now.isPlaylist &&
        now.range == mine.range &&
        now.reciterId == mine.reciterId;
  }

  /// Pause or play again, from the lock-screen reader's button.
  Future<void> toggle() async {
    final c = _controller;
    if (c == null || !active) return;
    await c.playPause();
  }

  void _changed() {
    final c = _controller;
    final b = _bridge;
    if (c == null || b == null) return;
    if (!active || c.value.status == QuranAudioStatus.idle) {
      unawaited(b.reportAudio(active: false, playing: false));
      _stop();
      return;
    }
    final v = c.value;
    final playing =
        v.status == QuranAudioStatus.playing ||
        v.status == QuranAudioStatus.buffering ||
        v.status == QuranAudioStatus.loading;
    final clip = v.clip;
    final ref = clip == null || clip.isBismillah ? _sent?.ref : clip.ref;
    final next = (playing: playing, ref: ref);
    if (next == _sent) return;
    _sent = next;
    unawaited(b.reportAudio(active: true, playing: playing, ref: ref));
  }

  void _stop() {
    _controller?.removeListener(_changed);
    _controller = null;
    _plan = null;
    _sent = null;
  }
}

/// "Open in the app" from the lock-screen reader: the app opens the Quran
/// reader at that ayah, the way a tapped ayah reminder does (the listener
/// in the app shell opens it once the app is on screen).
void openQuranFromLockScreen(QuranRef ref) {
  quranAyahReminderOpenRequests.value = null;
  quranAyahReminderOpenRequests.value = (ref.surah, ref.ayah);
}

/// Connects the lock-screen bridge at app start, before any screen: a
/// press on "listen" may be what started the app (no screen at all then).
Future<void> attachQuranLockBridge(
  ProviderContainer container, {
  QuranLockBridge? bridge,
}) async {
  final b = bridge ?? QuranLockBridge();
  if (!b.available) return;
  try {
    final pending = await b.attach(
      (from, end, bangla) =>
          startQuranLockListen(container, from, end, bangla: bangla, bridge: b),
      onOpen: openQuranFromLockScreen,
      onToggle: _lockAudio.toggle,
    );
    if (pending != null) {
      unawaited(
        startQuranLockListen(
          container,
          pending.ref,
          pending.end,
          bangla: pending.bangla,
          bridge: b,
        ),
      );
    }
    final open = await b.takePendingOpen();
    if (open != null) openQuranFromLockScreen(open);
  } on Object catch (e) {
    debugPrint('quran lock attach failed: $e');
  }
}
