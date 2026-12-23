/// Quran audio, Phase 2 (docs/notes/quran-audio-phase2.md): the stable name
/// of one recitation file on the phone, and which files a download needs.
///
/// A file is named by reciter + recording edition + quality + surah + ayah
/// (ayah 0 = that surah's own bismillah file). The same name is used for a
/// permanent download and for a temporary cache file, in two separate
/// folders, so nothing is ever fetched twice.
library;

import 'quran_audio.dart';
import 'quran_models.dart';

class QuranAudioFileKey implements Comparable<QuranAudioFileKey> {
  const QuranAudioFileKey({
    required this.reciterId,
    required this.edition,
    required this.quality,
    required this.surah,
    required this.ayah,
  });

  final String reciterId;
  final String edition;
  final QuranAudioQuality quality;
  final int surah;

  /// 0 for the surah's bismillah file.
  final int ayah;

  bool get isBismillah => ayah == 0;

  static String _p3(int n) => n.toString().padLeft(3, '0');

  /// `alafasy/murattal-everyayah/64/002030.mp3`
  String get relativePath =>
      '$reciterId/$edition/${quality.kbps}/${_p3(surah)}${_p3(ayah)}.mp3';

  /// The set (reciter, edition, quality) the file belongs to.
  String get setId => '$reciterId/$edition/${quality.kbps}';

  String get id => relativePath;

  static QuranAudioFileKey? parse(String relativePath) {
    final m = RegExp(
      r'^([a-z0-9_-]+)/([a-z0-9_-]+)/(\d+)/(\d{3})(\d{3})\.mp3$',
    ).firstMatch(relativePath.replaceAll('\\', '/'));
    if (m == null) return null;
    final kbps = int.parse(m.group(3)!);
    final quality = QuranAudioQuality.values
        .where((q) => q.kbps == kbps)
        .firstOrNull;
    if (quality == null) return null;
    return QuranAudioFileKey(
      reciterId: m.group(1)!,
      edition: m.group(2)!,
      quality: quality,
      surah: int.parse(m.group(4)!),
      ayah: int.parse(m.group(5)!),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is QuranAudioFileKey && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  int compareTo(QuranAudioFileKey other) => id.compareTo(other.id);

  @override
  String toString() => id;
}

/// The key of a plan's clip (its ayah, or the surah's bismillah file).
QuranAudioFileKey quranAudioKeyOf(QuranAudioPlan plan, QuranAudioClip clip) {
  final reciter = quranReciterById(plan.reciterId);
  return QuranAudioFileKey(
    reciterId: plan.reciterId,
    edition: reciter?.edition ?? 'default',
    quality: plan.quality,
    // A surah's bismillah is the reciter's Al-Fatihah 1:1: one shared file.
    surah: clip.isBismillah ? 1 : clip.ref.surah,
    ayah: clip.isBismillah ? 1 : clip.ref.ayah,
  );
}

/// What a download covers. [playlist] (Playlist Phase 04): the unique
/// files of a saved playlist, any ayahs in any order; never a saved range
/// record.
enum QuranAudioDownloadKind { ayah, range, surah, quran, playlist }

/// Every file a download needs, each once: the range's ayahs and, when it
/// starts a surah at ayah 1, the bismillah file (1:1), the same files the
/// player would play.
List<QuranAudioFileKey> quranAudioKeysFor({
  required QuranData data,
  required String reciterId,
  required QuranAudioQuality quality,
  required QuranRef start,
  required QuranRef end,
}) {
  final plan = planQuranAudio(
    data: data,
    start: start,
    end: end,
    reciterId: reciterId,
    quality: quality,
  );
  if (!plan.isValid) return const [];
  // Each file once (the bismillah file is 1:1 for every surah).
  return {for (final c in plan.clips) quranAudioKeyOf(plan, c)}.toList();
}

/// The range of a whole surah, or of the whole Quran.
QuranRange quranSurahRange(QuranData data, int surah) => QuranRange(
  QuranRef(surah, 1),
  QuranRef(surah, data.surah(surah).ayahCount),
);

QuranRange quranWholeRange(QuranData data) => QuranRange(
  const QuranRef(1, 1),
  QuranRef(QuranData.surahCount, data.surah(QuranData.surahCount).ayahCount),
);

/// Rough size before a download, from the measured EveryAyah folders
/// (Alafasy 64 kbps: 824 MB for 6236 files ≈ 132 KB a file; 128 kbps about
/// twice). Only for the mobile-data question; the real size is shown as
/// files arrive.
int quranAudioEstimateBytes(int files, QuranAudioQuality quality) =>
    files * (quality == QuranAudioQuality.kbps128 ? 265000 : 132000);
