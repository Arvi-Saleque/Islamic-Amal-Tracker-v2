import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_audio_files.dart';
import 'quran_audio_downloads.dart';
import 'quran_audio_storage.dart';
import 'quran_repository.dart';

/// A plan whose clips first try the files on the phone (Phase 2):
/// downloaded file > cached file > main stream (kept as cache while it
/// plays) > verified fallback. A clip with none of these still fails with
/// an error; it is never skipped by itself.
class QuranAudioResolved {
  const QuranAudioResolved({
    required this.plan,
    required this.downloaded,
    required this.cached,
  });

  final QuranAudioPlan plan;
  final int downloaded;
  final int cached;

  int get total => plan.clips.length;
  int get onPhone => downloaded + cached;
}

Future<QuranAudioResolved> resolveQuranAudioPlan(
  QuranAudioPlan plan,
  QuranAudioStorage storage,
) async {
  if (!plan.isValid) {
    return QuranAudioResolved(plan: plan, downloaded: 0, cached: 0);
  }
  var downloaded = 0, cached = 0;
  final clips = <QuranAudioClip>[];
  for (final clip in plan.clips) {
    final key = quranAudioKeyOf(plan, clip);
    final streams = [
      for (final c in clip.candidates)
        if (!c.isLocal) c,
    ];
    final List<QuranAudioCandidate> candidates;
    if (await storage.hasDownload(key)) {
      downloaded++;
      candidates = [
        QuranAudioCandidate(
          QuranAudioCandidate.downloadSourceId,
          Uri.file(storage.download(key).path),
        ),
        ...streams,
      ];
    } else if (await storage.hasCache(key)) {
      cached++;
      await storage.touchCache(key);
      candidates = [
        QuranAudioCandidate(
          QuranAudioCandidate.cacheSourceId,
          Uri.file(storage.cache(key).path),
        ),
        ...streams,
      ];
    } else {
      // The main source's file is kept in the cache while it plays (only
      // the main one, so a cached file is always the published file).
      // If keeping it fails (the cache goes through a small server on the
      // phone), the same address is tried once more without the cache,
      // before the fallback source.
      candidates = [
        for (final (i, c) in streams.indexed) ...[
          if (i == 0 && clip.start == null && clip.end == null)
            QuranAudioCandidate(
              c.sourceId,
              c.url,
              cacheFile: storage.cache(key).path,
            ),
          c,
        ],
      ];
    }
    clips.add(
      QuranAudioClip(
        ref: clip.ref,
        isBismillah: clip.isBismillah,
        candidates: candidates,
        start: clip.start,
        end: clip.end,
      ),
    );
  }
  return QuranAudioResolved(
    plan: plan.withClips(clips),
    downloaded: downloaded,
    cached: cached,
  );
}

/// Files on the phone and the download queue, shared by the audio pages.
class QuranAudioLibrary {
  QuranAudioLibrary({required this.storage, required this.downloads});

  final QuranAudioStorage storage;
  final QuranAudioDownloadManager downloads;

  /// The plan with local files first. The cache is kept under its limit,
  /// never removing the files of this plan.
  Future<QuranAudioResolved> resolve(QuranAudioPlan plan) async {
    final resolved = await resolveQuranAudioPlan(plan, storage);
    final keep = {for (final c in plan.clips) quranAudioKeyOf(plan, c).id};
    unawaited(
      storage
          .evictCache(downloads.cacheLimitBytes, keep: keep)
          .catchError((Object _) => 0),
    );
    return resolved;
  }
}

final quranAudioLibraryProvider = FutureProvider<QuranAudioLibrary>((
  ref,
) async {
  final data = await ref.watch(quranDataProvider.future);
  final storage = await QuranAudioStorage.open();
  final prefs = await SharedPreferences.getInstance();
  final fetcher = HttpQuranAudioFetcher();
  final downloads = QuranAudioDownloadManager(
    storage: storage,
    data: data,
    fetcher: fetcher,
    network: ConnectivityQuranAudioNetwork(),
    prefs: prefs,
    notifier: LocalQuranDownloadNotifier(),
  );
  ref.onDispose(downloads.dispose);
  unawaited(downloads.open());
  return QuranAudioLibrary(storage: storage, downloads: downloads);
});
