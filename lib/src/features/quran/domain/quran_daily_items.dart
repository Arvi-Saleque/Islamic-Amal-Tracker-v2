import 'dart:convert';

import 'quran_models.dart';

/// One place on the Quran home's "প্রতিদিনের তিলাওয়াত": a whole surah, or
/// a part of one (Ayat al-Kursi, the end of Al-Baqarah).
///
/// Stored by [key]: `surah:18`, `ayah:2:255`, `range:2:285-286`. The key
/// never changes, so the user's list keeps working across versions.
class QuranDailyItem {
  const QuranDailyItem.surah(this.surah) : from = 1, to = null;

  const QuranDailyItem.part(this.surah, this.from, this.to);

  final int surah;

  /// First ayah of a part; 1 for a whole surah.
  final int from;

  /// Last ayah of a part; null for a whole surah. Equal to [from] for one
  /// ayah.
  final int? to;

  bool get isWholeSurah => to == null;
  bool get isOneAyah => to != null && to == from;

  QuranRef get start => QuranRef(surah, from);

  /// The ayahs to read for a part; null for a whole surah.
  QuranRange? get range => to == null
      ? null
      : QuranRange(QuranRef(surah, from), QuranRef(surah, to!));

  String get key {
    if (to == null) return 'surah:$surah';
    if (to == from) return 'ayah:$surah:$from';
    return 'range:$surah:$from-$to';
  }

  static QuranDailyItem? fromKey(String key) {
    final parts = key.split(':');
    int? n(String s) => int.tryParse(s);
    switch (parts) {
      case ['surah', final s] when _surahOk(n(s)):
        return QuranDailyItem.surah(n(s)!);
      case ['ayah', final s, final a] when _surahOk(n(s)) && _ayahOk(n(a)):
        return QuranDailyItem.part(n(s)!, n(a)!, n(a));
      case ['range', final s, final r] when _surahOk(n(s)):
        final ends = r.split('-');
        if (ends.length != 2) return null;
        final from = n(ends[0]);
        final to = n(ends[1]);
        if (!_ayahOk(from) || !_ayahOk(to) || to! < from!) return null;
        return QuranDailyItem.part(n(s)!, from, to);
    }
    return null;
  }

  static bool _surahOk(int? s) => s != null && s >= 1 && s <= 114;
  static bool _ayahOk(int? a) => a != null && a >= 1 && a <= 286;

  @override
  bool operator ==(Object other) => other is QuranDailyItem && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Ayat al-Kursi (2:255).
const quranAyatulKursi = QuranDailyItem.part(2, 255, 255);

/// The last two ayat of Al-Baqarah (2:285-286).
const quranBaqarahLastTwo = QuranDailyItem.part(2, 285, 286);

/// The list before the user arranges it: Al-Kahf, Al-Mulk, Ayat al-Kursi,
/// As-Sajdah, Ya-Sin.
const quranDefaultDailyItems = [
  QuranDailyItem.surah(18),
  QuranDailyItem.surah(67),
  quranAyatulKursi,
  QuranDailyItem.surah(32),
  QuranDailyItem.surah(36),
];

/// Offered under "যোগ করুন" (those not already in the list).
const quranSuggestedDailyItems = [
  QuranDailyItem.surah(18),
  QuranDailyItem.surah(67),
  quranAyatulKursi,
  QuranDailyItem.surah(32),
  QuranDailyItem.surah(36),
  quranBaqarahLastTwo,
  QuranDailyItem.surah(55),
  QuranDailyItem.surah(56),
  QuranDailyItem.surah(1),
  QuranDailyItem.surah(112),
];

/// When a daily item is usually read, for the line under its name.
enum QuranDailyWhen {
  friday,
  beforeSleep,
  afterPrayer,
  afterIsha,
  night,
  anyTime,
}

QuranDailyWhen? quranDailyWhen(QuranDailyItem item) => switch (item.key) {
  'surah:18' => QuranDailyWhen.friday,
  'surah:67' || 'surah:32' => QuranDailyWhen.beforeSleep,
  'ayah:2:255' => QuranDailyWhen.afterPrayer,
  'range:2:285-286' => QuranDailyWhen.afterIsha,
  'surah:56' => QuranDailyWhen.night,
  'surah:36' => QuranDailyWhen.anyTime,
  _ => null,
};

/// The stored list: a JSON list of keys. Null or broken = the default;
/// an empty list stays empty (the user removed them all). Unknown and
/// repeated keys are dropped.
List<QuranDailyItem> quranDailyItemsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return quranDefaultDailyItems;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return quranDefaultDailyItems;
    final seen = <String>{};
    return [
      for (final k in decoded)
        if (k is String)
          if (QuranDailyItem.fromKey(k) case final item?)
            if (seen.add(item.key)) item,
    ];
  } on FormatException {
    return quranDefaultDailyItems;
  }
}

String quranDailyItemsToJson(List<QuranDailyItem> items) =>
    jsonEncode([for (final i in items) i.key]);
