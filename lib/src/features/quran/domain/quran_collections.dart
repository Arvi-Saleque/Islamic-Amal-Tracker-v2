import 'dart:convert';

import '../../../core/theme/app_mark_palette.dart';
import 'quran_models.dart';

/// The icons a collection can have (screen 03). Stored by [id].
enum QuranCollectionIcon {
  folder('folder'),
  heart('heart'),
  star('star'),
  quran('quran'),
  crescent('crescent'),
  leaf('leaf'),
  bookmark('bookmark');

  const QuranCollectionIcon(this.id);

  /// Stored with the collection; never change one.
  final String id;

  /// The six the editor offers ([bookmark] is only for suggestions).
  static const picks = [folder, heart, star, quran, crescent, leaf];

  static QuranCollectionIcon byId(Object? id) => QuranCollectionIcon.values
      .firstWhere((i) => i.id == id, orElse: () => QuranCollectionIcon.folder);
}

/// The longest name a collection can have.
const quranCollectionNameMax = 50;

/// One ayah in a collection.
class QuranCollectionItem {
  const QuranCollectionItem({required this.ref, required this.addedAt});

  final QuranRef ref;
  final DateTime addedAt;

  Map<String, Object?> toJson() => {
    's': ref.surah,
    'a': ref.ayah,
    'at': addedAt.toUtc().toIso8601String(),
  };

  static QuranCollectionItem? fromMap(Object? value) {
    if (value is! Map) return null;
    final s = _int(value['s']);
    final a = _int(value['a']);
    if (s == null || a == null || s < 1 || a < 1) return null;
    return QuranCollectionItem(
      ref: QuranRef(s, a),
      addedAt: _date(value['at']),
    );
  }
}

/// A named group of saved ayahs ("প্রিয় আয়াত", "মুখস্থ করব"). An ayah can
/// be in several; a collection holds no ayah text, only references, so
/// deleting one never touches a bookmark, note or highlight. [items] are
/// in the user's own order.
class QuranCollection {
  const QuranCollection({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.icon = QuranCollectionIcon.folder,
    this.color = AppMarkColor.gold,
    this.pinned = false,
    this.items = const [],
  });

  final String id;
  final String name;
  final QuranCollectionIcon icon;
  final AppMarkColor color;
  final bool pinned;
  final DateTime createdAt;

  /// The last change to the collection or its ayahs.
  final DateTime updatedAt;
  final List<QuranCollectionItem> items;

  int get count => items.length;

  bool contains(QuranRef ref) => items.any((i) => i.ref == ref);

  /// The ayah added last, if any.
  QuranCollectionItem? get lastAdded {
    QuranCollectionItem? last;
    for (final i in items) {
      if (last == null || !i.addedAt.isBefore(last.addedAt)) last = i;
    }
    return last;
  }

  QuranCollection copyWith({
    String? name,
    QuranCollectionIcon? icon,
    AppMarkColor? color,
    bool? pinned,
    DateTime? updatedAt,
    List<QuranCollectionItem>? items,
  }) => QuranCollection(
    id: id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    pinned: pinned ?? this.pinned,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    items: items ?? this.items,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'icon': icon.id,
    'color': color.id,
    if (pinned) 'pinned': true,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'items': [for (final i in items) i.toJson()],
  };

  static QuranCollection? fromMap(Object? value) {
    if (value is! Map) return null;
    final id = value['id'];
    final name = '${value['name'] ?? ''}'.trim();
    if (id is! String || id.isEmpty || name.isEmpty) return null;
    final created = _date(value['created_at']);
    final seen = <QuranRef>{};
    final items = <QuranCollectionItem>[];
    final raw = value['items'];
    if (raw is List) {
      for (final r in raw) {
        final item = QuranCollectionItem.fromMap(r);
        if (item != null && seen.add(item.ref)) items.add(item);
      }
    }
    return QuranCollection(
      id: id,
      name: name,
      icon: QuranCollectionIcon.byId(value['icon']),
      color: AppMarkColor.byId(value['color']),
      pinned: value['pinned'] == true,
      createdAt: created,
      updatedAt: value['updated_at'] == null
          ? created
          : _date(value['updated_at']),
      items: items,
    );
  }
}

/// The collections saved in [raw], in the user's own order. Bad entries,
/// a second collection with the same id and a second copy of an ayah in
/// one collection are dropped.
List<QuranCollection> quranCollectionsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return const [];
  }
  if (decoded is! List) return const [];
  final ids = <String>{};
  final list = <QuranCollection>[];
  for (final item in decoded) {
    final c = QuranCollection.fromMap(item);
    if (c != null && ids.add(c.id)) list.add(c);
  }
  return list;
}

String quranCollectionsToJson(List<QuranCollection> list) =>
    jsonEncode([for (final c in list) c.toJson()]);

/// The name as compared for "already exists": trimmed, one space between
/// words, case ignored.
String quranCollectionNameKey(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// True when another collection than [exceptId] already has [name].
bool quranCollectionNameTaken(
  List<QuranCollection> list,
  String name, {
  String? exceptId,
}) {
  final key = quranCollectionNameKey(name);
  return list.any(
    (c) => c.id != exceptId && quranCollectionNameKey(c.name) == key,
  );
}

/// The collections that hold [ref], in the user's order.
List<QuranCollection> quranCollectionsOf(
  List<QuranCollection> list,
  QuranRef ref,
) => [
  for (final c in list)
    if (c.contains(ref)) c,
];

/// How "আমার কালেকশন" is sorted (screen 07).
enum QuranCollectionSort { updated, name, mostAyahs, custom }

/// [list] sorted by [sort]; pinned collections always come first.
List<QuranCollection> sortQuranCollections(
  List<QuranCollection> list,
  QuranCollectionSort sort,
) {
  final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
  int compare((int, QuranCollection) a, (int, QuranCollection) b) {
    if (a.$2.pinned != b.$2.pinned) return a.$2.pinned ? -1 : 1;
    final by = switch (sort) {
      QuranCollectionSort.updated => b.$2.updatedAt.compareTo(a.$2.updatedAt),
      QuranCollectionSort.name => quranCollectionNameKey(
        a.$2.name,
      ).compareTo(quranCollectionNameKey(b.$2.name)),
      QuranCollectionSort.mostAyahs => b.$2.count - a.$2.count,
      QuranCollectionSort.custom => 0,
    };
    return by != 0 ? by : a.$1 - b.$1;
  }

  indexed.sort(compare);
  return [for (final e in indexed) e.$2];
}

/// How saved ayahs are sorted (screens 06 and 08).
enum QuranSavedSort { newest, oldest, mushaf, custom }

/// [items] (with the time each was saved) sorted by [sort]; [custom]
/// keeps the given order.
List<T> sortQuranSaved<T>(
  List<T> items,
  QuranSavedSort sort, {
  required QuranRef Function(T) refOf,
  required DateTime Function(T) savedAt,
}) {
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final by = switch (sort) {
      QuranSavedSort.newest => savedAt(b.$2).compareTo(savedAt(a.$2)),
      QuranSavedSort.oldest => savedAt(a.$2).compareTo(savedAt(b.$2)),
      QuranSavedSort.mushaf => refOf(a.$2).compareTo(refOf(b.$2)),
      QuranSavedSort.custom => 0,
    };
    return by != 0 ? by : a.$1 - b.$1;
  });
  return [for (final e in indexed) e.$2];
}

/// A collection offered the first time (screen 02); only the ones the
/// user ticks are made. The name comes from the app's language.
enum QuranSuggestedCollection {
  favourite(QuranCollectionIcon.heart, AppMarkColor.pink),
  memorize(QuranCollectionIcon.quran, AppMarkColor.teal),
  duas(QuranCollectionIcon.crescent, AppMarkColor.purple),
  readAgain(QuranCollectionIcon.bookmark, AppMarkColor.gold),
  inspiration(QuranCollectionIcon.star, AppMarkColor.orange);

  const QuranSuggestedCollection(this.icon, this.color);

  final QuranCollectionIcon icon;
  final AppMarkColor color;
}

int? _int(Object? v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v'));

DateTime _date(Object? v) =>
    DateTime.tryParse('${v ?? ''}')?.toLocal() ?? DateTime(2000);
