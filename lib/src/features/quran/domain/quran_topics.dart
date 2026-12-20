import '../../../core/database/app_database.dart';
import '../../dua/utils/dua_l10n_helper.dart';
import '../../dua/utils/quranic_dua_filter_helper.dart';
import 'quran_models.dart';

/// Duas and messages of the dua book's "কুরআনিক দোয়া": what they are.
enum QuranTopicKind { dua, message }

/// One ayah (or a few) of the Quranic dua book, as a topic for the Quran
/// search: where it is, its broad topic (the dua screen's filter groups)
/// and its heading and short context. The text itself comes from the
/// Quran.
class QuranTopicAyah {
  const QuranTopicAyah({
    required this.id,
    required this.range,
    required this.topicKey,
    required this.topicBn,
    required this.topicEn,
    required this.kind,
    required this.headingBn,
    required this.headingEn,
    required this.contextBn,
    required this.contextEn,
  });

  final String id;
  final QuranRange range;
  final String topicKey;
  final String topicBn;
  final String topicEn;
  final QuranTopicKind kind;
  final String headingBn;
  final String headingEn;
  final String contextBn;
  final String contextEn;

  String heading({required bool bangla}) =>
      _first(bangla ? headingBn : headingEn, bangla ? headingEn : headingBn);

  String context({required bool bangla}) =>
      _first(bangla ? contextBn : contextEn, bangla ? contextEn : contextBn);

  String topic({required bool bangla}) =>
      _first(bangla ? topicBn : topicEn, bangla ? topicEn : topicBn);

  /// True when it shares an ayah with [surah] [from]..[to] (all of
  /// [surah] when both ends are null).
  bool overlaps(int surah, {int? from, int? to}) {
    if (range.start.surah != surah) return false;
    final lo = from ?? 1;
    final hi = to ?? from ?? 999;
    return range.start.ayah <= hi && range.end.ayah >= lo;
  }
}

String _first(String a, String b) => a.trim().isNotEmpty ? a.trim() : b.trim();

/// The topic ayahs among [entries]: the Quranic dua book's entries with a
/// valid surah and ayah, in the Quran's order.
List<QuranTopicAyah> quranTopicAyahsFrom(Iterable<DuaEntry> entries) {
  final list = <QuranTopicAyah>[];
  for (final entry in entries) {
    final meta = DuaL10nHelper.metadataOf(entry);
    if (meta['book_id'] != 'quranic_dua') continue;
    final info = QuranicDuaInfo.fromEntry(
      entry,
      fallbackCategoryId: entry.categoryId,
      fallbackCategoryName: '',
    );
    final surah = info.surahNo;
    final start = info.ayahStart;
    if (surah == null || start == null || surah < 1 || surah > 114) continue;
    final end = (info.ayahEnd ?? start) < start
        ? start
        : (info.ayahEnd ?? start);
    String text(String key) => meta[key] is String ? meta[key] as String : '';
    list.add(
      QuranTopicAyah(
        id: entry.id,
        range: QuranRange(QuranRef(surah, start), QuranRef(surah, end)),
        topicKey: info.categoryKey,
        topicBn: info.categoryLabelBn,
        topicEn: info.categoryLabelEn,
        kind: meta['kind'] == 'dua'
            ? QuranTopicKind.dua
            : QuranTopicKind.message,
        headingBn: text('heading_bn'),
        headingEn: text('heading_en'),
        contextBn: text('ayah_context_bn'),
        contextEn: text('ayah_context_en'),
      ),
    );
  }
  list.sort((a, b) => a.range.start.compareTo(b.range.start));
  return list;
}

/// One topic to pick: its key, names and how many ayahs it has.
typedef QuranTopicOption = ({String key, String bn, String en, int count});

/// The topics in [ayahs], the biggest first.
List<QuranTopicOption> quranTopicOptions(List<QuranTopicAyah> ayahs) {
  final counts = <String, int>{};
  final names = <String, QuranTopicAyah>{};
  for (final a in ayahs) {
    counts[a.topicKey] = (counts[a.topicKey] ?? 0) + 1;
    names.putIfAbsent(a.topicKey, () => a);
  }
  final keys = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  return [
    for (final k in keys)
      (key: k, bn: names[k]!.topicBn, en: names[k]!.topicEn, count: counts[k]!),
  ];
}

/// [ayahs] narrowed by surah and ayah range, topic and kind (null = any).
List<QuranTopicAyah> filterQuranTopics(
  List<QuranTopicAyah> ayahs, {
  int? surah,
  int? from,
  int? to,
  String? topicKey,
  QuranTopicKind? kind,
}) => [
  for (final a in ayahs)
    if ((surah == null || a.overlaps(surah, from: from, to: to)) &&
        (topicKey == null || a.topicKey == topicKey) &&
        (kind == null || a.kind == kind))
      a,
];
