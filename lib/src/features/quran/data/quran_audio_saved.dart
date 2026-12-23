import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_audio_files.dart';
import '../domain/quran_models.dart';
import 'quran_audio_downloads.dart';
import 'quran_audio_library.dart';
import 'quran_audio_storage.dart';
import 'quran_repository.dart';

/// Saved recitations (audio UI batch 4, Scenes 15, 16, 18).
///
/// The files on the phone are shared: one file per reciter + edition +
/// quality + ayah, whatever download asked for it (Phase 2). So that a
/// download can be listed and deleted as the range it was asked for, each
/// download asked for from the new download sheet is remembered here as a
/// small record (no files are moved or renamed). Files that no record
/// covers (downloaded before records existed) show as one entry per run
/// of ayahs that follow each other in a surah.

/// A download the listener asked for.
class QuranAudioSavedRange {
  const QuranAudioSavedRange({
    required this.reciterId,
    required this.quality,
    required this.start,
    required this.end,
    required this.kind,
    required this.savedAt,
  });

  final String reciterId;
  final QuranAudioQuality quality;
  final QuranRef start;
  final QuranRef end;
  final QuranAudioDownloadKind kind;
  final DateTime savedAt;

  QuranRange get range => QuranRange(start, end);

  bool sameAs(QuranAudioSavedRange o) =>
      o.reciterId == reciterId &&
      o.quality == quality &&
      o.start == start &&
      o.end == end;

  Map<String, Object> toJson() => {
    'reciter': reciterId,
    'kbps': quality.kbps,
    'from': '${start.surah}:${start.ayah}',
    'to': '${end.surah}:${end.ayah}',
    'kind': kind.name,
    'saved': savedAt.toUtc().toIso8601String(),
  };

  static QuranAudioSavedRange? fromJson(Object? json) {
    if (json is! Map) return null;
    QuranRef? ref(Object? v) {
      final p = '$v'.split(':');
      if (p.length != 2) return null;
      final a = int.tryParse(p[0]), b = int.tryParse(p[1]);
      return a == null || b == null ? null : QuranRef(a, b);
    }

    final start = ref(json['from']), end = ref(json['to']);
    final quality = QuranAudioQuality.values
        .where((q) => q.kbps == json['kbps'])
        .firstOrNull;
    final kind = QuranAudioDownloadKind.values
        .where((k) => k.name == json['kind'])
        .firstOrNull;
    final reciter = json['reciter'];
    if (start == null || end == null || quality == null || kind == null) {
      return null;
    }
    if (reciter is! String) return null;
    return QuranAudioSavedRange(
      reciterId: reciter,
      quality: quality,
      start: start,
      end: end,
      kind: kind,
      savedAt:
          DateTime.tryParse('${json['saved']}') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class QuranAudioSavedStore {
  QuranAudioSavedStore([Future<SharedPreferences> Function()? prefs])
    : _prefs = prefs ?? SharedPreferences.getInstance;

  static const key = 'quran_audio_saved_ranges_v1';

  final Future<SharedPreferences> Function() _prefs;

  Future<List<QuranAudioSavedRange>> load() async {
    final raw = (await _prefs()).getString(key);
    if (raw == null) return [];
    try {
      return [
        for (final j in jsonDecode(raw) as List)
          ?QuranAudioSavedRange.fromJson(j),
      ];
    } on Object {
      return [];
    }
  }

  Future<void> _write(List<QuranAudioSavedRange> all) async => (await _prefs())
      .setString(key, jsonEncode([for (final r in all) r.toJson()]));

  /// Remembers [range]; asking for the same range again keeps one record.
  Future<void> add(QuranAudioSavedRange range) async {
    final all = await load();
    if (all.any(range.sameAs)) return;
    await _write([...all, range]);
  }

  Future<void> remove(QuranAudioSavedRange range) async {
    final all = await load();
    await _write([
      for (final r in all)
        if (!r.sameAs(range)) r,
    ]);
  }
}

final quranAudioSavedStoreProvider = Provider<QuranAudioSavedStore>(
  (ref) => QuranAudioSavedStore(),
);

/// One saved recitation as the list shows it.
class QuranAudioSavedEntry {
  QuranAudioSavedEntry({
    required this.reciterId,
    required this.quality,
    required this.range,
    required this.kind,
    required this.keys,
    required this.present,
    required this.bytes,
    this.record,
  });

  final String reciterId;
  final QuranAudioQuality quality;
  final QuranRange range;
  final QuranAudioDownloadKind kind;

  /// Every file the range needs, and those on the phone.
  final Set<QuranAudioFileKey> keys;
  final Set<QuranAudioFileKey> present;
  final int bytes;

  /// The listener's own request; null for files found without one.
  final QuranAudioSavedRange? record;

  bool get complete => present.length >= keys.length;

  /// The range's ayahs (the shared bismillah file is not one of them) and
  /// how many of them are on the phone.
  int ayahCount(QuranData data) =>
      data.indexOf(range.end) - data.indexOf(range.start) + 1;

  int ayahsOnPhone(QuranData data) {
    final have = {for (final k in present) (k.surah, k.ayah)};
    var n = 0;
    final first = data.indexOf(range.start), last = data.indexOf(range.end);
    for (var i = first; i <= last; i++) {
      final r = data.refAt(i);
      if (have.contains((r.surah, r.ayah))) n++;
    }
    return n;
  }
}

/// The saved list: the listener's records that still have a file on the
/// phone, then the files no record covers, as runs of following ayahs per
/// recording and surah. Different reciters and qualities never mix.
List<QuranAudioSavedEntry> quranAudioSavedEntries({
  required QuranData data,
  required List<QuranAudioSavedRange> records,
  required Map<QuranAudioFileKey, int> files,
}) {
  final out = <QuranAudioSavedEntry>[];
  final covered = <QuranAudioFileKey>{};
  // Sets whose Al-Fatiha 1:1 a record lists as an ayah (not only as the
  // bismillah of another surah).
  final fatihaListed = <String>{};
  for (final r in records) {
    final keys = quranAudioKeysFor(
      data: data,
      reciterId: r.reciterId,
      quality: r.quality,
      start: r.start,
      end: r.end,
    ).toSet();
    if (keys.isEmpty) continue;
    final present = {
      for (final k in keys)
        if (files.containsKey(k)) k,
    };
    if (present.isEmpty) continue;
    covered.addAll(keys);
    if (r.start == const QuranRef(1, 1)) {
      fatihaListed.addAll({for (final k in keys) k.setId});
    }
    out.add(
      QuranAudioSavedEntry(
        reciterId: r.reciterId,
        quality: r.quality,
        range: r.range,
        kind: r.kind,
        keys: keys,
        present: present,
        bytes: present.fold(0, (s, k) => s + files[k]!),
        record: r,
      ),
    );
  }
  // Files without a record: by recording and surah, runs of ayahs.
  final loose = <String, List<QuranAudioFileKey>>{};
  for (final k in files.keys) {
    // 1:1 is also every surah's bismillah, so a record using it as the
    // bismillah doesn't take Al-Fatiha's first ayah away from the list.
    final fatiha = k.surah == 1 && k.ayah == 1;
    if (covered.contains(k) && !(fatiha && !fatihaListed.contains(k.setId))) {
      continue;
    }
    loose.putIfAbsent('${k.setId}|${k.surah}', () => []).add(k);
  }
  for (final group in loose.values) {
    group.sort((a, b) => a.ayah.compareTo(b.ayah));
    var run = <QuranAudioFileKey>[];
    void flush() {
      if (run.isEmpty) return;
      final first = run.first, last = run.last;
      final count = data.surah(first.surah).ayahCount;
      final whole = first.ayah == 1 && last.ayah == count;
      final set = run.toSet();
      // A run from ayah 1 (not Al-Fatiha, not At-Tawbah) plays the shared
      // bismillah file first, so it needs that file too.
      if (first.ayah == 1 && first.surah != 1 && first.surah != 9) {
        final b = QuranAudioFileKey(
          reciterId: first.reciterId,
          edition: first.edition,
          quality: first.quality,
          surah: 1,
          ayah: 1,
        );
        if (files.containsKey(b)) set.add(b);
      }
      out.add(
        QuranAudioSavedEntry(
          reciterId: first.reciterId,
          quality: first.quality,
          range: QuranRange(
            QuranRef(first.surah, first.ayah),
            QuranRef(first.surah, last.ayah),
          ),
          kind: whole
              ? QuranAudioDownloadKind.surah
              : first == last
              ? QuranAudioDownloadKind.ayah
              : QuranAudioDownloadKind.range,
          keys: set,
          present: set,
          bytes: set.fold(0, (s, k) => s + files[k]!),
        ),
      );
      run = [];
    }

    for (final k in group) {
      if (k.isBismillah) continue;
      if (run.isNotEmpty && k.ayah != run.last.ayah + 1) flush();
      run.add(k);
    }
    flush();
  }
  out.sort((a, b) {
    final c = data
        .indexOf(a.range.start)
        .compareTo(data.indexOf(b.range.start));
    if (c != 0) return c;
    return '${a.reciterId}${a.quality.kbps}'.compareTo(
      '${b.reciterId}${b.quality.kbps}',
    );
  });
  return out;
}

/// What deleting [entry] does: the files only it needs go; files another
/// saved range still needs stay.
class QuranAudioDeletePlan {
  const QuranAudioDeletePlan({
    required this.entry,
    required this.remove,
    required this.keep,
    required this.bytes,
  });

  final QuranAudioSavedEntry entry;
  final Set<QuranAudioFileKey> remove;
  final Set<QuranAudioFileKey> keep;

  /// Room the deletion frees.
  final int bytes;
}

///
/// [alsoNeeded]: files a download still under way asks for, which stay too
/// (so deleting never cancels another download).
QuranAudioDeletePlan quranAudioDeletePlan(
  QuranAudioSavedEntry entry,
  List<QuranAudioSavedEntry> all,
  Map<QuranAudioFileKey, int> files, {
  Iterable<QuranAudioFileKey> alsoNeeded = const [],
}) {
  final needed = <QuranAudioFileKey>{
    for (final other in all)
      if (!identical(other, entry)) ...other.keys,
    ...alsoNeeded,
  };
  final remove = <QuranAudioFileKey>{};
  final keep = <QuranAudioFileKey>{};
  for (final k in entry.present) {
    (needed.contains(k) ? keep : remove).add(k);
  }
  return QuranAudioDeletePlan(
    entry: entry,
    remove: remove,
    keep: keep,
    bytes: remove.fold(0, (s, k) => s + (files[k] ?? 0)),
  );
}

/// Carries out [plan]: no download may write those files meanwhile
/// (`beforeDelete`), the queue always goes on afterwards, and the record
/// goes only when its files did.
Future<void> quranAudioDelete(
  QuranAudioDeletePlan plan, {
  required QuranAudioStorage storage,
  required QuranAudioDownloadManager downloads,
  required QuranAudioSavedStore store,
}) async {
  final remove = plan.remove;
  await downloads.beforeDelete(remove.contains);
  try {
    await storage.deleteDownloads(remove);
  } finally {
    await downloads.afterDelete();
  }
  final record = plan.entry.record;
  if (record != null) await store.remove(record);
}

/// The saved list with what it needs to act on it.
class QuranAudioSavedState {
  const QuranAudioSavedState({
    required this.entries,
    required this.files,
    required this.cacheBytes,
    required this.library,
  });

  final List<QuranAudioSavedEntry> entries;
  final Map<QuranAudioFileKey, int> files;
  final int? cacheBytes;
  final QuranAudioLibrary? library;

  int get downloadBytes => files.values.fold(0, (s, b) => s + b);
}

/// Read again whenever a download page opens or something is deleted.
final quranAudioSavedProvider =
    FutureProvider.autoDispose<QuranAudioSavedState>((ref) async {
      final data = await ref.watch(quranDataProvider.future);
      QuranAudioLibrary? lib;
      try {
        lib = await ref.watch(quranAudioLibraryProvider.future);
      } on Object {
        lib = null;
      }
      if (lib == null) {
        return const QuranAudioSavedState(
          entries: [],
          files: {},
          cacheBytes: null,
          library: null,
        );
      }
      final files = await lib.storage.downloadFiles();
      final records = await ref.watch(quranAudioSavedStoreProvider).load();
      int? cache;
      try {
        cache = await lib.storage.cacheBytes();
      } on Object {
        cache = null;
      }
      return QuranAudioSavedState(
        entries: quranAudioSavedEntries(
          data: data,
          records: records,
          files: files,
        ),
        files: files,
        cacheBytes: cache,
        library: lib,
      );
    });
