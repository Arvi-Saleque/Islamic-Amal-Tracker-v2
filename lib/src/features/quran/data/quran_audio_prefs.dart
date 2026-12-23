import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/quran_audio.dart';
import 'quran_audio_library.dart';
import 'quran_audio_storage.dart';

/// The reciter and quality the listener confirmed on "কারি ও অডিওর মান"
/// (audio UI Scene 04), kept on this phone for the next time. Only these
/// two choices: nothing about listening is logged anywhere.
class QuranAudioChoice {
  const QuranAudioChoice({
    this.reciterId = 'alafasy',
    this.quality = QuranAudioQuality.kbps64,
  });

  final String reciterId;
  final QuranAudioQuality quality;

  QuranReciter get reciter =>
      quranReciterById(reciterId) ?? quranReciterAlafasy;

  /// The same choice made valid: a reciter that still exists and a quality
  /// some source really has for it.
  QuranAudioChoice get checked {
    final r = quranReciterById(reciterId) ?? quranReciterAlafasy;
    final qualities = quranAudioQualitiesFor(r.id);
    final q = qualities.contains(quality)
        ? quality
        : (qualities.isEmpty ? QuranAudioQuality.kbps64 : qualities.first);
    return QuranAudioChoice(reciterId: r.id, quality: q);
  }

  @override
  bool operator ==(Object other) =>
      other is QuranAudioChoice &&
      other.reciterId == reciterId &&
      other.quality == quality;

  @override
  int get hashCode => Object.hash(reciterId, quality);
}

/// The qualities some source really serves for [reciterId], lowest first.
List<QuranAudioQuality> quranAudioQualitiesFor(
  String reciterId, {
  List<QuranAudioSource> sources = quranAudioSources,
}) => [
  for (final q in QuranAudioQuality.values)
    if (sources.any((s) => s.supports(reciterId, q))) q,
];

class QuranAudioChoiceStore {
  QuranAudioChoiceStore([Future<SharedPreferences> Function()? prefs])
    : _prefs = prefs ?? SharedPreferences.getInstance;

  static const key = 'quran_audio_choice_v1';

  final Future<SharedPreferences> Function() _prefs;

  Future<QuranAudioChoice> load() async {
    final raw = (await _prefs()).getString(key);
    if (raw == null) return const QuranAudioChoice();
    try {
      final json = jsonDecode(raw) as Map;
      final kbps = (json['kbps'] as num).toInt();
      return QuranAudioChoice(
        reciterId: json['reciter']! as String,
        quality: QuranAudioQuality.values.firstWhere(
          (q) => q.kbps == kbps,
          orElse: () => QuranAudioQuality.kbps64,
        ),
      ).checked;
    } catch (_) {
      return const QuranAudioChoice();
    }
  }

  Future<void> save(QuranAudioChoice choice) async =>
      (await _prefs()).setString(
        key,
        jsonEncode({
          'v': 1,
          'reciter': choice.reciterId,
          'kbps': choice.quality.kbps,
        }),
      );
}

final quranAudioChoiceStoreProvider = Provider<QuranAudioChoiceStore>(
  (ref) => QuranAudioChoiceStore(),
);

/// Which ayahs of each surah are downloaded, per reciter + quality
/// (the set id of [QuranAudioSetUsage]). Empty when the phone's audio
/// folder can't be opened; never a cached copy (the cache can be cleared
/// at any time, so it doesn't count as offline).
class QuranAudioDownloaded {
  const QuranAudioDownloaded([this._sets = const {}]);

  factory QuranAudioDownloaded.of(QuranAudioUsage usage) =>
      QuranAudioDownloaded({
        for (final s in usage.sets)
          s.id: {
            for (final e in s.surahs.entries) e.key: Set.of(e.value.ayahs),
          },
      });

  final Map<String, Map<int, Set<int>>> _sets;

  static String setId(QuranReciter reciter, QuranAudioQuality quality) =>
      '${reciter.id}/${reciter.edition}/${quality.kbps}';

  Set<int> ayahsOf(QuranAudioChoice choice, int surah) =>
      _sets[setId(choice.reciter, choice.quality)]?[surah] ?? const {};

  /// How many of the ayahs [from]..[to] of [surah] are downloaded.
  int countIn(QuranAudioChoice choice, int surah, int from, int to) {
    final have = ayahsOf(choice, surah);
    if (have.isEmpty) return 0;
    var n = 0;
    for (var a = from; a <= to; a++) {
      if (have.contains(a)) n++;
    }
    return n;
  }
}

/// What is downloaded now; read again each time a picker opens.
final quranAudioDownloadedProvider =
    FutureProvider.autoDispose<QuranAudioDownloaded>((ref) async {
      try {
        final lib = await ref.watch(quranAudioLibraryProvider.future);
        return QuranAudioDownloaded.of(await lib.storage.downloadsUsage());
      } on Object {
        return const QuranAudioDownloaded();
      }
    });
