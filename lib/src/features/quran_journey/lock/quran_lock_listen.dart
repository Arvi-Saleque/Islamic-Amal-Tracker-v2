import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran/data/quran_audio_library.dart';
import '../../quran/data/quran_audio_prefs.dart';
import '../../quran/data/quran_audio_service.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/domain/quran_audio.dart';
import '../../quran/domain/quran_audio_files.dart';
import '../../quran/domain/quran_models.dart';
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
  } on Object catch (e) {
    debugPrint('quran lock listen failed: $e');
  }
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
          startQuranLockListen(container, from, end, bangla: bangla),
    );
    if (pending != null) {
      unawaited(
        startQuranLockListen(
          container,
          pending.ref,
          pending.end,
          bangla: pending.bangla,
        ),
      );
    }
  } on Object catch (e) {
    debugPrint('quran lock attach failed: $e');
  }
}
