import '../domain/quran_models.dart';

/// Parses Tanzil's `quran-data.xml` (tanzil.net, Quran metadata, kept in
/// `assets/quran/` exactly as downloaded):
///
/// ```xml
/// <sura index="1" ayas="7" start="0" name="الفاتحة" tname="Al-Faatiha"
///       ename="The Opening" type="Meccan" order="5" rukus="1" />
/// <juz index="1" sura="1" aya="1" />   (also quarter, manzil, ruku, page)
/// <sajda index="1" sura="7" aya="206" type="recommended" />
/// ```
QuranMetadata parseTanzilMetadataXml(String xml) {
  // Drop comments (the copyright block) so their text is never parsed.
  final body = xml.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
  final element = RegExp(
    r'<(sura|juz|quarter|manzil|ruku|page|sajda)\s([^>]*?)/?>',
  );
  final attribute = RegExp(r'([A-Za-z_]+)\s*=\s*"([^"]*)"');

  final surahs = <SurahInfo>[];
  final lists = <String, List<(int, QuranRef)>>{
    'juz': [],
    'quarter': [],
    'manzil': [],
    'ruku': [],
    'page': [],
  };
  final sajdas = <(int, SajdaPlace)>[];

  for (final m in element.allMatches(body)) {
    final attrs = {
      for (final a in attribute.allMatches(m.group(2)!))
        a.group(1)!: a.group(2)!,
    };
    int number(String key) {
      final v = int.tryParse(attrs[key] ?? '');
      if (v == null) {
        throw FormatException('Quran metadata: <${m.group(1)}> has no $key');
      }
      return v;
    }

    final tag = m.group(1)!;
    if (tag == 'sura') {
      surahs.add(
        SurahInfo(
          number: number('index'),
          ayahCount: number('ayas'),
          startIndex: number('start'),
          nameAr: attrs['name'] ?? '',
          nameTranslit: attrs['tname'] ?? '',
          nameEnMeaning: attrs['ename'] ?? '',
          isMakki: attrs['type'] == 'Meccan',
          revelationOrder: number('order'),
          rukuCount: number('rukus'),
        ),
      );
    } else if (tag == 'sajda') {
      sajdas.add((
        number('index'),
        SajdaPlace(
          QuranRef(number('sura'), number('aya')),
          obligatory: attrs['type'] == 'obligatory',
        ),
      ));
    } else {
      lists[tag]!.add((
        number('index'),
        QuranRef(number('sura'), number('aya')),
      ));
    }
  }

  surahs.sort((a, b) => a.number - b.number);
  List<QuranRef> ordered(List<(int, QuranRef)> items) {
    items.sort((a, b) => a.$1 - b.$1);
    for (var i = 0; i < items.length; i++) {
      if (items[i].$1 != i + 1) {
        throw FormatException('Quran metadata: division ${i + 1} missing');
      }
    }
    return [for (final item in items) item.$2];
  }

  sajdas.sort((a, b) => a.$1 - b.$1);
  for (var i = 0; i < surahs.length; i++) {
    if (surahs[i].number != i + 1) {
      throw FormatException('Quran metadata: surah ${i + 1} missing');
    }
  }

  return QuranMetadata(
    surahs: surahs,
    juzStarts: ordered(lists['juz']!),
    hizbQuarterStarts: ordered(lists['quarter']!),
    manzilStarts: ordered(lists['manzil']!),
    rukuStarts: ordered(lists['ruku']!),
    pageStarts: ordered(lists['page']!),
    sajdas: [for (final s in sajdas) s.$2],
  );
}
