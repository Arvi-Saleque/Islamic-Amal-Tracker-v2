import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_audio_files.dart';

/// Where recitation files live on the phone (Phase 2,
/// docs/notes/quran-audio-phase2.md). App-private only, never in the repo.
///
/// * downloads: what the listener chose to keep, under the app's support
///   folder; removed only by the listener.
/// * cache: files kept while streaming, under the app's cache folder, with
///   a size limit; clearing it never touches downloads.
///
/// A file is complete only once it sits under its final name: every write
/// goes to `name.part` first and is renamed after it was checked.
class QuranAudioStorage {
  QuranAudioStorage({required this.downloadsRoot, required this.cacheRoot});

  final Directory downloadsRoot;
  final Directory cacheRoot;

  static Future<QuranAudioStorage> open() async {
    final support = await getApplicationSupportDirectory();
    final cache = await getApplicationCacheDirectory();
    return QuranAudioStorage(
      downloadsRoot: Directory('${support.path}/quran-audio/downloads'),
      cacheRoot: Directory('${cache.path}/quran-audio-cache'),
    );
  }

  File download(QuranAudioFileKey key) =>
      File('${downloadsRoot.path}/${key.relativePath}');

  File cache(QuranAudioFileKey key) =>
      File('${cacheRoot.path}/${key.relativePath}');

  static Future<bool> _complete(File f) async {
    try {
      if (!await f.exists()) return false;
      if (await File('${f.path}.part').exists()) return false;
      return await f.length() > 0;
    } on FileSystemException {
      return false;
    }
  }

  Future<bool> hasDownload(QuranAudioFileKey key) => _complete(download(key));

  Future<bool> hasCache(QuranAudioFileKey key) => _complete(cache(key));

  /// Marks a cache file as just used (the cache drops the oldest first).
  Future<void> touchCache(QuranAudioFileKey key) async {
    try {
      await cache(key).setLastModified(DateTime.now());
    } on FileSystemException {
      // gone: nothing to keep fresh
    }
  }

  Future<List<(QuranAudioFileKey, File)>> _files(Directory root) async {
    final out = <(QuranAudioFileKey, File)>[];
    if (!await root.exists()) return out;
    await for (final e in root.list(recursive: true, followLinks: false)) {
      if (e is! File || !e.path.endsWith('.mp3')) continue;
      final rel = e.path.substring(root.path.length + 1);
      final key = QuranAudioFileKey.parse(rel);
      if (key != null) out.add((key, e));
    }
    return out;
  }

  Future<QuranAudioUsage> downloadsUsage() async {
    final sets = <String, QuranAudioSetUsage>{};
    for (final (key, file) in await _files(downloadsRoot)) {
      final size = await file.length();
      final set = sets.putIfAbsent(
        key.setId,
        () => QuranAudioSetUsage(
          reciterId: key.reciterId,
          edition: key.edition,
          quality: key.quality,
        ),
      );
      set.bytes += size;
      set.files++;
      final s = set.surahs.putIfAbsent(key.surah, () => QuranAudioSurahUsage());
      s.bytes += size;
      if (key.isBismillah) {
        s.hasBismillah = true;
      } else {
        s.ayahs.add(key.ayah);
      }
    }
    return QuranAudioUsage(
      sets.values.toList()..sort((a, b) => a.id.compareTo(b.id)),
    );
  }

  Future<int> cacheBytes() async {
    var total = 0;
    for (final (_, f) in await _files(cacheRoot)) {
      total += await f.length();
    }
    return total;
  }

  /// Drops the least recently used cache files until the cache is at most
  /// [maxBytes], never one in [keep] (playing now). Leftover `.part` files
  /// older than an hour go too. Returns the bytes freed.
  Future<int> evictCache(int maxBytes, {Set<String> keep = const {}}) async {
    var freed = 0;
    if (!await cacheRoot.exists()) return 0;
    final now = DateTime.now();
    await for (final e in cacheRoot.list(recursive: true)) {
      if (e is File && e.path.endsWith('.part')) {
        final age = now.difference(await e.lastModified());
        if (age > const Duration(hours: 1)) {
          freed += await e.length();
          await _delete(e);
        }
      }
    }
    final files = <(QuranAudioFileKey, File, int, DateTime)>[];
    var total = 0;
    for (final (key, f) in await _files(cacheRoot)) {
      final size = await f.length();
      total += size;
      files.add((key, f, size, await f.lastModified()));
    }
    files.sort((a, b) => a.$4.compareTo(b.$4));
    for (final (key, f, size, _) in files) {
      if (total <= maxBytes) break;
      if (keep.contains(key.id)) continue;
      await _delete(f);
      await _delete(File('${f.path}.mime'));
      total -= size;
      freed += size;
    }
    return freed;
  }

  static Future<void> _delete(FileSystemEntity e) async {
    try {
      if (await e.exists()) await e.delete(recursive: true);
    } on FileSystemException {
      // already gone or held open: the next pass tries again
    }
  }

  Future<void> clearCache() => _delete(cacheRoot);

  Future<int> deleteSurah(String setId, int surah) async {
    var n = 0;
    for (final (key, f) in await _files(downloadsRoot)) {
      if (key.setId == setId && key.surah == surah) {
        await _delete(f);
        n++;
      }
    }
    return n;
  }

  Future<void> deleteSet(String setId) =>
      _delete(Directory('${downloadsRoot.path}/$setId'));

  Future<void> deleteReciter(String reciterId) =>
      _delete(Directory('${downloadsRoot.path}/$reciterId'));

  Future<void> deleteAllDownloads() => _delete(downloadsRoot);

  /// Every downloaded file with its size (audio UI batch 4: saved ranges).
  Future<Map<QuranAudioFileKey, int>> downloadFiles() async => {
    for (final (key, f) in await _files(downloadsRoot)) key: await f.length(),
  };

  /// Deletes exactly these downloaded files (and any of their leftovers);
  /// returns how many were there.
  Future<int> deleteDownloads(Iterable<QuranAudioFileKey> keys) async {
    var n = 0;
    for (final k in keys) {
      final f = download(k);
      if (await f.exists()) n++;
      await _delete(f);
      await _delete(File('${f.path}.part'));
      await _delete(File('${f.path}.src'));
    }
    // A file held open (or a read-only folder) can survive: say so.
    var left = 0;
    for (final k in keys) {
      if (await download(k).exists()) left++;
    }
    if (left > 0) {
      throw FileSystemException('$left recitation files could not be deleted');
    }
    return n;
  }

  /// Copies a complete cache file into downloads (through `.part`).
  /// False when it could not be copied whole; a full phone still throws.
  Future<bool> promoteCache(QuranAudioFileKey key) async {
    final src = cache(key);
    if (!await hasCache(key)) return false;
    final dst = download(key);
    final part = File('${dst.path}.part');
    try {
      await part.parent.create(recursive: true);
      final size = await src.length();
      await src.copy(part.path);
      if (await part.length() != size) {
        await _delete(part);
        return false;
      }
      await part.rename(dst.path);
      return true;
    } on FileSystemException catch (e) {
      await _delete(part);
      if (e.osError?.errorCode == 28) rethrow;
      return false;
    }
  }
}

class QuranAudioSurahUsage {
  final Set<int> ayahs = {};
  bool hasBismillah = false;
  int bytes = 0;
}

class QuranAudioSetUsage {
  QuranAudioSetUsage({
    required this.reciterId,
    required this.edition,
    required this.quality,
  });

  final String reciterId;
  final String edition;
  final QuranAudioQuality quality;
  int bytes = 0;
  int files = 0;
  final Map<int, QuranAudioSurahUsage> surahs = {};

  String get id => '$reciterId/$edition/${quality.kbps}';

  int get ayahCount => surahs.values.fold(0, (sum, s) => sum + s.ayahs.length);
}

class QuranAudioUsage {
  const QuranAudioUsage(this.sets);

  final List<QuranAudioSetUsage> sets;

  int get bytes => sets.fold(0, (sum, s) => sum + s.bytes);
}

/// md5 sums EveryAyah publishes per folder (`000_checksum.md5`), fetched
/// once and kept beside the downloads.
class QuranAudioChecksums {
  QuranAudioChecksums({
    required this.dir,
    required Future<String?> Function(Uri url) fetchText,
  }) : _fetchText = fetchText;

  final Directory dir;
  final Future<String?> Function(Uri url) _fetchText;
  final Map<String, Future<Map<String, String>>> _loaded = {};

  /// The EveryAyah folder of a file's set (null: no published sums).
  static String? folderOf(QuranAudioFileKey key) =>
      EveryAyahSource.folders[key.reciterId]?[key.quality];

  Future<String?> md5For(QuranAudioFileKey key) async {
    final folder = folderOf(key);
    if (folder == null) return null;
    final sums = await (_loaded[folder] ??= _load(folder));
    final name = key.relativePath.split('/').last;
    return sums[name];
  }

  Future<Map<String, String>> _load(String folder) async {
    final file = File('${dir.path}/$folder.md5');
    String? text;
    try {
      if (await file.exists()) text = await file.readAsString();
    } on FileSystemException {
      text = null;
    }
    if (text == null) {
      text = await _fetchText(
        Uri.parse('${EveryAyahSource.base}/$folder/000_checksum.md5'),
      );
      if (text != null && parse(text).isNotEmpty) {
        try {
          await file.parent.create(recursive: true);
          await file.writeAsString(text);
        } on FileSystemException {
          // keep it in memory only
        }
      }
    }
    if (text == null) _loaded.remove(folder); // try again next time
    return text == null ? const {} : parse(text);
  }

  /// Lines like `d41d8cd9...  002030.mp3` (or `*002030.mp3`).
  static Map<String, String> parse(String text) {
    final out = <String, String>{};
    for (final line in const LineSplitter().convert(text)) {
      final m = RegExp(
        r'^([0-9a-fA-F]{32})\s+\*?(?:.*/)?(\d{6}\.mp3)\s*$',
      ).firstMatch(line.trim());
      if (m != null) out[m.group(2)!] = m.group(1)!.toLowerCase();
    }
    return out;
  }
}

Future<String> md5OfFile(File f) async =>
    (await md5.bind(f.openRead()).first).toString();

/// The start of an MP3: an ID3 tag or an MPEG frame sync.
bool looksLikeMp3(List<int> head) {
  if (head.length >= 3 &&
      head[0] == 0x49 &&
      head[1] == 0x44 &&
      head[2] == 0x33) {
    return true;
  }
  return head.length >= 2 && head[0] == 0xFF && (head[1] & 0xE0) == 0xE0;
}
