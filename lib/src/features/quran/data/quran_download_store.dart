import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/quran_download.dart';
import '../domain/quran_models.dart';
import '../domain/quran_translation.dart';
import 'quran_repository.dart';
import 'quran_translation_repository.dart';

/// Why a download did not finish.
class QuranDownloadException implements Exception {
  const QuranDownloadException(this.reason);

  /// 'offline', 'server' or 'damaged' (the file was not the one expected).
  final String reason;

  @override
  String toString() => 'QuranDownloadException($reason)';
}

/// Downloaded files, in the app's own support folder (not visible to the
/// user, removed with the app).
class QuranDownloadStore {
  QuranDownloadStore({
    Future<Directory> Function()? folder,
    HttpClient? http,
    String baseUrl = quranDataRepoBase,
  }) : _folder = folder ?? _defaultFolder,
       _http = http,
       _baseUrl = baseUrl;

  final Future<Directory> Function() _folder;
  final HttpClient? _http;
  final String _baseUrl;

  static Future<Directory> _defaultFolder() async {
    final base = await getApplicationSupportDirectory();
    return Directory(p.join(base.path, 'quran_downloads'));
  }

  Future<File> fileFor(QuranDownloadItem item) async =>
      File(p.join((await _folder()).path, '${item.id}.json.gz'));

  /// Downloaded and complete (a file of the expected size).
  Future<bool> has(QuranDownloadItem item) async {
    final file = await fileFor(item);
    return await file.exists() && await file.length() == item.bytes;
  }

  /// Downloads [item], reporting progress from 0 to 1. The file is kept
  /// only when its sha256 matches; nothing half-written stays behind.
  Future<void> download(
    QuranDownloadItem item, {
    void Function(double progress)? onProgress,
  }) async {
    final target = await fileFor(item);
    await target.parent.create(recursive: true);
    final part = File('${target.path}.part');
    final http = _http ?? HttpClient();
    try {
      final request = await http.getUrl(Uri.parse('$_baseUrl${item.path}'));
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw const QuranDownloadException('server');
      }
      final sink = part.openWrite();
      var received = 0;
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call((received / item.bytes).clamp(0, 1).toDouble());
        }
      } finally {
        await sink.close();
      }
      final digest = await sha256.bind(part.openRead()).first;
      if (digest.toString() != item.sha256) {
        throw const QuranDownloadException('damaged');
      }
      await part.rename(target.path);
    } on SocketException {
      throw const QuranDownloadException('offline');
    } on HttpException {
      throw const QuranDownloadException('offline');
    } finally {
      if (await part.exists()) await part.delete();
      if (_http == null) http.close();
    }
  }

  Future<void> delete(QuranDownloadItem item) async {
    final file = await fileFor(item);
    if (await file.exists()) await file.delete();
  }

  /// The downloaded file's text.
  Future<String> read(QuranDownloadItem item) async {
    final bytes = await (await fileFor(item)).readAsBytes();
    return utf8.decode(gzip.decode(bytes));
  }
}

final quranDownloadStoreProvider = Provider<QuranDownloadStore>(
  (ref) => QuranDownloadStore(),
);

/// One download's state on this phone.
sealed class QuranDownloadStatus {
  const QuranDownloadStatus();
}

class QuranNotDownloaded extends QuranDownloadStatus {
  const QuranNotDownloaded({this.failure});

  /// Why the last try failed, if it did.
  final String? failure;
}

class QuranDownloading extends QuranDownloadStatus {
  const QuranDownloading(this.progress);
  final double progress;
}

class QuranDownloaded extends QuranDownloadStatus {
  const QuranDownloaded();
}

/// Every download's state, by id.
class QuranDownloadsController
    extends AsyncNotifier<Map<String, QuranDownloadStatus>> {
  @override
  Future<Map<String, QuranDownloadStatus>> build() async {
    final store = ref.watch(quranDownloadStoreProvider);
    return {
      for (final item in quranDownloads)
        item.id: await store.has(item)
            ? const QuranDownloaded()
            : const QuranNotDownloaded(),
    };
  }

  void _set(String id, QuranDownloadStatus status) {
    final current = state.value ?? const {};
    state = AsyncData({...current, id: status});
  }

  /// The run that owns each item's download now; a run that is no longer
  /// here was cancelled and stops at its next piece.
  final _runs = <String, Object>{};

  Future<void> download(QuranDownloadItem item) async {
    final status = state.value?[item.id];
    if (status is QuranDownloading || status is QuranDownloaded) return;
    final run = Object();
    _runs[item.id] = run;
    _set(item.id, const QuranDownloading(0));
    var shown = 0.0;
    try {
      await ref
          .read(quranDownloadStoreProvider)
          .download(
            item,
            onProgress: (progress) {
              if (_runs[item.id] != run) {
                throw const QuranDownloadException('cancelled');
              }
              // A few updates a second are enough for the bar.
              if (progress - shown < 0.02 && progress < 1) return;
              shown = progress;
              _set(item.id, QuranDownloading(progress));
            },
          );
      if (_runs[item.id] == run) _set(item.id, const QuranDownloaded());
    } on QuranDownloadException catch (e) {
      if (_runs[item.id] == run) {
        _set(
          item.id,
          QuranNotDownloaded(
            failure: e.reason == 'cancelled' ? null : e.reason,
          ),
        );
      }
    } on Object catch (e) {
      debugPrint('quran download ${item.id}: $e');
      if (_runs[item.id] == run) {
        _set(item.id, const QuranNotDownloaded(failure: 'server'));
      }
    } finally {
      if (_runs[item.id] == run) _runs.remove(item.id);
    }
  }

  /// Stops [item]'s download; nothing of it stays on the phone.
  void cancel(QuranDownloadItem item) {
    if (state.value?[item.id] is! QuranDownloading) return;
    _runs.remove(item.id);
    _set(item.id, const QuranNotDownloaded());
  }

  Future<void> delete(QuranDownloadItem item) async {
    await ref.read(quranDownloadStoreProvider).delete(item);
    ref.invalidate(quranDownloadedTextProvider(item.id));
    _set(item.id, const QuranNotDownloaded());
  }
}

final quranDownloadsProvider =
    AsyncNotifierProvider<
      QuranDownloadsController,
      Map<String, QuranDownloadStatus>
    >(QuranDownloadsController.new);

QuranTranslation _parseDownload(
  ({String id, String raw, List<QuranRef> order}) job,
) => parseQuranTranslation(
  QuranDownloadItem.byId(job.id)!.info,
  job.raw,
  job.order,
);

/// A downloaded item's text, read once and kept while the app runs.
final quranDownloadedTextProvider =
    FutureProvider.family<QuranTranslation, String>((ref, id) async {
      ref.keepAlive();
      final item = QuranDownloadItem.byId(id);
      if (item == null) throw ArgumentError.value(id, 'id');
      final data = await ref.watch(quranDataProvider.future);
      final raw = await ref.read(quranDownloadStoreProvider).read(item);
      final order = [for (var i = 0; i < data.ayahCount; i++) data.refAt(i)];
      return compute(_parseDownload, (id: id, raw: raw, order: order));
    });

/// The downloaded tafsirs, in the page's order.
final quranDownloadedTafsirsProvider = Provider<List<QuranDownloadItem>>((ref) {
  final states = ref.watch(quranDownloadsProvider).value ?? const {};
  return [
    for (final item in quranDownloads)
      if (item.kind == QuranDownloadKind.tafsir &&
          states[item.id] is QuranDownloaded)
        item,
  ];
});

/// Whether the phone has a network now (Wi-Fi or mobile data), for the
/// download list. True when it can't be told, so nothing is held back
/// for no reason; a download that then fails says why.
final quranOnlineProvider = StreamProvider<bool>((ref) async* {
  bool online(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);
  try {
    final connectivity = Connectivity();
    yield online(await connectivity.checkConnectivity());
    yield* connectivity.onConnectivityChanged.map(online);
  } on Object {
    yield true;
  }
});
