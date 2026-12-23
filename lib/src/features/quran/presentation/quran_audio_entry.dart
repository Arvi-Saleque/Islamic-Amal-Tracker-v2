import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../data/quran_audio_library.dart';
import '../data/quran_audio_prefs.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_repository.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_audio_files.dart';
import '../domain/quran_models.dart';
import 'quran_audio_player_screen.dart';
import 'quran_l10n.dart';

/// Ways into the audio from reading (audio UI Scene 01): the surah reader,
/// an ayah's menu and the bookmarks. Each starts [range] on the one shared
/// player with the listener's saved reciter and quality (Scene 02's
/// choice), the phone's own files first, and opens the full player.
/// [from]: the ayah to start at (a bismillah before it is not played,
/// except when the range itself starts there).
///
/// Works from a context that may close right after (a menu): it reads
/// what it needs first and keeps nothing of that context.
Future<bool> listenQuranRange(
  BuildContext context, {
  required QuranRange range,
  QuranRef? from,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final nav = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final bangla = context.isBangla;
  final failed = AppLocalizations.of(context).quranDlCouldNotPlay;
  try {
    final data = await container.read(quranDataProvider.future);
    final choice = await container.read(quranAudioChoiceStoreProvider).load();
    final plan = planQuranAudio(
      data: data,
      start: range.start,
      end: range.end,
      reciterId: choice.reciterId,
      quality: choice.quality,
    );
    if (!plan.isValid) throw StateError('no plan');
    var at = 0;
    if (from != null && from != range.start) {
      at = plan.clips.indexWhere((c) => !c.isBismillah && c.ref == from);
      if (at < 0) at = 0;
    }
    final host = container.read(quranAudioHostProvider);
    final controller = await host.obtain(QuranAudioLabels(bangla: bangla));
    quranAudioOpenPlayerOnNotificationTap(host, nav);
    var resolved = plan;
    try {
      final lib = await container.read(quranAudioLibraryProvider.future);
      resolved = (await lib.resolve(plan)).plan;
    } on Object {
      resolved = plan;
    }
    await controller.start(resolved, fromClip: at);
  } on Object {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failed)));
    return false;
  }
  if (nav.mounted) unawaited(openQuranAudioPlayer(nav.context));
  return true;
}

/// From [ayah] to the end of the reader's open [range] when the ayah is
/// inside it (reader range 30–40, from 35: 35–40), else to the end of its
/// surah.
Future<bool> listenQuranFrom(
  BuildContext context,
  QuranRef ayah, {
  QuranRange? range,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  QuranRef end = ayah;
  try {
    final data = await container.read(quranDataProvider.future);
    final at = data.indexOf(ayah);
    if (range != null &&
        at >= data.indexOf(range.start) &&
        at <= data.indexOf(range.end)) {
      end = range.end;
    } else {
      end = quranSurahRange(data, ayah.surah).end;
    }
  } on Object {
    end = ayah;
  }
  if (!context.mounted) return false;
  return listenQuranRange(context, range: QuranRange(ayah, end), from: ayah);
}

/// Just this ayah.
Future<bool> listenQuranAyah(BuildContext context, QuranRef ayah) =>
    listenQuranRange(context, range: QuranRange(ayah, ayah));
