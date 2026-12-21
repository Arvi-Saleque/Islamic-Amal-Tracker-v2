import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';

import '../domain/quran_audio.dart';

/// The test page's "check sources" button (Phase 0): asks every source for
/// every clip of a plan, on the phone itself, and measures what comes back.
/// It downloads no audio body (HEAD requests); durations come from the
/// player reading each file's header.

class QuranAudioProbeRow {
  const QuranAudioProbeRow({
    required this.clip,
    required this.sourceId,
    required this.url,
    this.status,
    this.bytes,
    this.contentType,
    this.acceptRanges,
    this.cacheControl,
    this.lastModified,
    this.duration,
    this.error,
  });

  final QuranAudioClip clip;
  final String sourceId;
  final Uri url;
  final int? status;
  final int? bytes;
  final String? contentType;
  final String? acceptRanges;
  final String? cacheControl;
  final String? lastModified;
  final Duration? duration;
  final String? error;

  bool get ok => status == 200 && error == null;

  QuranAudioProbeRow withDuration(Duration? d, String? err) =>
      QuranAudioProbeRow(
        clip: clip,
        sourceId: sourceId,
        url: url,
        status: status,
        bytes: bytes,
        contentType: contentType,
        acceptRanges: acceptRanges,
        cacheControl: cacheControl,
        lastModified: lastModified,
        duration: d,
        error: error ?? err,
      );
}

class QuranAudioProbeResult {
  const QuranAudioProbeResult(this.plan, this.rows);

  final QuranAudioPlan plan;
  final List<QuranAudioProbeRow> rows;

  Iterable<String> get sourceIds => rows.map((r) => r.sourceId).toSet();

  List<QuranAudioProbeRow> of(String sourceId) => [
    for (final r in rows)
      if (r.sourceId == sourceId) r,
  ];

  int totalBytes(String sourceId) =>
      of(sourceId).fold(0, (sum, r) => sum + (r.bytes ?? 0));

  Duration totalDuration(String sourceId) => of(
    sourceId,
  ).fold(Duration.zero, (sum, r) => sum + (r.duration ?? Duration.zero));

  int failures(String sourceId) => of(sourceId).where((r) => !r.ok).length;

  /// Ayahs whose file has exactly the same size on both sources (a strong
  /// sign of the same recording), out of those both sources returned.
  ({int same, int compared}) sameSize(String a, String b) {
    var same = 0;
    var compared = 0;
    for (final ra in of(a)) {
      for (final rb in of(b)) {
        if (ra.clip.ref == rb.clip.ref &&
            ra.clip.isBismillah == rb.clip.isBismillah &&
            ra.bytes != null &&
            rb.bytes != null) {
          compared++;
          if (ra.bytes == rb.bytes) same++;
        }
      }
    }
    return (same: same, compared: compared);
  }

  /// A plain-text report the person can copy and send.
  String report() {
    final b = StringBuffer()
      ..writeln(
        'Quran audio check: ${plan.range} ${plan.reciterId} '
        '${plan.quality.kbps} kbps, ${plan.clips.length} clips',
      );
    for (final s in sourceIds) {
      final kb = (totalBytes(s) / 1024).toStringAsFixed(0);
      b.writeln(
        '$s: ${of(s).length - failures(s)}/${of(s).length} ok, '
        '$kb KB, ${_fmt(totalDuration(s))}',
      );
    }
    final ids = sourceIds.toList();
    if (ids.length > 1) {
      final m = sameSize(ids[0], ids[1]);
      b.writeln('same size ${ids[0]} vs ${ids[1]}: ${m.same}/${m.compared}');
    }
    for (final r in rows) {
      b.writeln(
        '${r.clip} ${r.sourceId} ${r.status ?? '-'} '
        '${r.bytes ?? '-'} B ${r.duration == null ? '-' : _fmt(r.duration!)} '
        '${r.contentType ?? ''} ranges=${r.acceptRanges ?? '-'} '
        'cache=${r.cacheControl ?? '-'} lm=${r.lastModified ?? '-'}'
        '${r.error == null ? '' : ' ERR ${r.error}'}',
      );
    }
    return b.toString();
  }

  static String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inMilliseconds / 1000 - m * 60;
    return '${m}m${s.toStringAsFixed(1)}s';
  }
}

/// One HEAD request: status code and headers (lower-case names).
typedef QuranHeadFetcher =
    Future<({int status, Map<String, String> headers})> Function(Uri url);

Future<({int status, Map<String, String> headers})> headWithHttpClient(
  Uri url,
) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final req = await client.headUrl(url);
    final res = await req.close().timeout(const Duration(seconds: 15));
    await res.drain<void>();
    final headers = <String, String>{};
    res.headers.forEach((name, values) => headers[name] = values.join(', '));
    return (status: res.statusCode, headers: headers);
  } finally {
    client.close(force: true);
  }
}

/// Reads one file's duration; the default opens it in a hidden player.
typedef QuranDurationReader = Future<Duration?> Function(Uri url);

Future<Duration?> readDurationWithPlayer(Uri url) async {
  final player = AudioPlayer(handleAudioSessionActivation: false);
  try {
    return await player
        .setUrl(url.toString())
        .timeout(const Duration(seconds: 20));
  } finally {
    unawaited(player.dispose());
  }
}

Future<QuranAudioProbeResult> probeQuranAudio(
  QuranAudioPlan plan, {
  QuranHeadFetcher? head,
  QuranDurationReader? readDuration,
  bool measureDurations = true,
  void Function(int done, int total)? onProgress,
}) async {
  final fetch = head ?? headWithHttpClient;
  final reader = readDuration ?? readDurationWithPlayer;
  final jobs = [
    for (final clip in plan.clips)
      for (final cand in clip.candidates) (clip: clip, cand: cand),
  ];
  final rows = <QuranAudioProbeRow>[];
  var done = 0;
  for (final job in jobs) {
    var row = await _head(fetch, job.clip, job.cand);
    if (measureDurations && row.ok) {
      try {
        row = row.withDuration(await reader(job.cand.url), null);
      } catch (e) {
        row = row.withDuration(null, 'duration: $e');
      }
    }
    rows.add(row);
    onProgress?.call(++done, jobs.length);
  }
  return QuranAudioProbeResult(plan, rows);
}

Future<QuranAudioProbeRow> _head(
  QuranHeadFetcher fetch,
  QuranAudioClip clip,
  QuranAudioCandidate cand,
) async {
  try {
    final res = await fetch(cand.url);
    final h = res.headers;
    return QuranAudioProbeRow(
      clip: clip,
      sourceId: cand.sourceId,
      url: cand.url,
      status: res.status,
      bytes: int.tryParse(h['content-length'] ?? ''),
      contentType: h['content-type'],
      acceptRanges: h['accept-ranges'],
      cacheControl: h['cache-control'],
      lastModified: h['last-modified'],
    );
  } catch (e) {
    return QuranAudioProbeRow(
      clip: clip,
      sourceId: cand.sourceId,
      url: cand.url,
      error: '$e',
    );
  }
}
