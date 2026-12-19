import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_download_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_download.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';

class _FakeStore implements QuranDownloadStore {
  _FakeStore(this.downloaded);

  final Set<String> downloaded;

  @override
  Future<bool> has(QuranDownloadItem item) async =>
      downloaded.contains(item.id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<List<String>> _shown(Set<String> downloaded) async {
  final saheeh = QuranTranslation(
    info: quranDownloadSaheehEn.info,
    texts: const ['In the name of Allah'],
    notice: '',
  );
  final container = ProviderContainer(
    overrides: [
      quranReaderPrefsProvider.overrideWith(
        (ref) =>
            Stream.value(const QuranReaderPrefs(translationIds: ['en.sahih'])),
      ),
      quranDownloadStoreProvider.overrideWithValue(_FakeStore(downloaded)),
      quranDownloadedTextProvider(
        quranDownloadSaheehEn.id,
      ).overrideWith((ref) async => saheeh),
    ],
  );
  addTearDown(container.dispose);
  container.listen(quranShownTranslationsProvider, (_, _) {});
  await container.read(quranReaderPrefsProvider.future);
  await container.read(quranDownloadsProvider.future);
  if (downloaded.isNotEmpty) {
    await container.read(
      quranDownloadedTextProvider(quranDownloadSaheehEn.id).future,
    );
  }
  return [
    for (final t in container.read(quranShownTranslationsProvider)) t.info.id,
  ];
}

void main() {
  test('a downloaded translation shows when picked', () async {
    expect(await _shown({'en.sahih'}), ['en.sahih']);
  });

  test('a picked translation that is not on the phone is left out', () async {
    expect(await _shown({}), isEmpty);
  });
}
