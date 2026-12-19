// Plain tests: a widget test's binding replaces HttpClient, so the
// local server tests live apart from the widget tests.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_download_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_download.dart';

/// A small file served by a local server, with its own hash.
final _payload = gzip.encode(utf8.encode('{"ayahs":[]}'));

QuranDownloadItem _item({String? sha}) => QuranDownloadItem(
  id: 'test_item',
  kind: QuranDownloadKind.tafsir,
  path: 'tafsir/test.json.gz',
  sha256: sha ?? sha256.convert(_payload).toString(),
  bytes: _payload.length,
  version: '',
  languageCode: 'bn',
  nameBn: 'পরীক্ষা',
  nameEn: 'Test',
  sourceName: 'Test',
  sourceUrl: 'https://example.com',
);

void main() {
  group('download store', () {
    late HttpServer server;
    late Directory folder;
    var status = HttpStatus.ok;

    setUp(() async {
      status = HttpStatus.ok;
      folder = await Directory.systemTemp.createTemp('quran_dl');
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        request.response.statusCode = status;
        if (status == HttpStatus.ok &&
            request.uri.path == '/tafsir/test.json.gz') {
          request.response.add(_payload);
        }
        await request.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
      await folder.delete(recursive: true);
    });

    QuranDownloadStore store() => QuranDownloadStore(
      folder: () async => folder,
      baseUrl: 'http://${server.address.host}:${server.port}/',
    );

    test('downloads, checks the hash, reads and removes', () async {
      final s = store();
      final item = _item();
      expect(await s.has(item), isFalse);
      final progress = <double>[];
      await s.download(item, onProgress: progress.add);
      expect(progress.last, 1);
      expect(await s.has(item), isTrue);
      expect(await s.read(item), '{"ayahs":[]}');
      expect(folder.listSync().whereType<File>().length, 1);
      await s.delete(item);
      expect(await s.has(item), isFalse);
    });

    test('a file with another hash is not kept', () async {
      final s = store();
      final item = _item(sha: '0' * 64);
      await expectLater(
        s.download(item),
        throwsA(
          isA<QuranDownloadException>().having(
            (e) => e.reason,
            'reason',
            'damaged',
          ),
        ),
      );
      expect(await s.has(item), isFalse);
      expect(folder.listSync(), isEmpty);
    });

    test('a server error is "server", nothing left behind', () async {
      status = HttpStatus.notFound;
      final s = store();
      await expectLater(
        s.download(_item()),
        throwsA(
          isA<QuranDownloadException>().having(
            (e) => e.reason,
            'reason',
            'server',
          ),
        ),
      );
      expect(folder.listSync(), isEmpty);
    });

    test('no connection is "offline"', () async {
      final closed = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = closed.port;
      await closed.close();
      final s = QuranDownloadStore(
        folder: () async => folder,
        baseUrl: 'http://127.0.0.1:$port/',
      );
      await expectLater(
        s.download(_item()),
        throwsA(
          isA<QuranDownloadException>().having(
            (e) => e.reason,
            'reason',
            'offline',
          ),
        ),
      );
    });
  });
}
