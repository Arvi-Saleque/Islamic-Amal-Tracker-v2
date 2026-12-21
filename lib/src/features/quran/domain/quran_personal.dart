import 'dart:convert';

import '../../../core/theme/app_mark_palette.dart';
import 'quran_models.dart';

// The reader's own marks on ayahs (step 05 part 2): highlights, personal
// notes and one-time reminders. Each lives on its own, by the ayah's
// reference: removing a bookmark, a collection or one of these never
// touches the others. All are the user's own (app_settings, their row
// only) and never shared.

/// An ayah highlighted in one of the five colours (screen 04).
class QuranHighlight {
  const QuranHighlight({
    required this.ref,
    required this.color,
    required this.at,
  });

  final QuranRef ref;
  final AppHighlightColor color;

  /// When it was highlighted or its colour last changed.
  final DateTime at;

  Map<String, Object?> toJson() => {
    's': ref.surah,
    'a': ref.ayah,
    'color': color.id,
    'at': at.toUtc().toIso8601String(),
  };

  static QuranHighlight? fromMap(Object? v) {
    if (v is! Map) return null;
    final ref = _ref(v);
    final color = AppHighlightColor.byId(v['color']);
    if (ref == null || color == null) return null;
    return QuranHighlight(ref: ref, color: color, at: _date(v['at']));
  }
}

/// The user's own note on an ayah (screen 05). Private: it is never added
/// to a shared ayah or shown to anyone else.
class QuranNote {
  const QuranNote({
    required this.ref,
    required this.text,
    required this.createdAt,
    required this.updatedAt,
    this.pinned = false,
  });

  final QuranRef ref;
  final String text;
  final bool pinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  QuranNote copyWith({String? text, bool? pinned, DateTime? updatedAt}) =>
      QuranNote(
        ref: ref,
        text: text ?? this.text,
        pinned: pinned ?? this.pinned,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toJson() => {
    's': ref.surah,
    'a': ref.ayah,
    'text': text,
    if (pinned) 'pinned': true,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  static QuranNote? fromMap(Object? v) {
    if (v is! Map) return null;
    final ref = _ref(v);
    final text = v['text'];
    if (ref == null || text is! String || text.trim().isEmpty) return null;
    final created = _date(v['created_at']);
    return QuranNote(
      ref: ref,
      text: text,
      pinned: v['pinned'] == true,
      createdAt: created,
      updatedAt: v['updated_at'] == null ? created : _date(v['updated_at']),
    );
  }
}

/// A one-time reminder to read an ayah again (screen 11).
class QuranAyahReminder {
  const QuranAyahReminder({
    required this.id,
    required this.ref,
    required this.at,
    required this.createdAt,
  });

  final String id;
  final QuranRef ref;

  /// When it rings, the phone's local time.
  final DateTime at;
  final DateTime createdAt;

  bool isActive(DateTime now) => at.isAfter(now);

  Map<String, Object?> toJson() => {
    'id': id,
    's': ref.surah,
    'a': ref.ayah,
    'at': at.toUtc().toIso8601String(),
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  static QuranAyahReminder? fromMap(Object? v) {
    if (v is! Map) return null;
    final ref = _ref(v);
    final id = v['id'];
    final at = DateTime.tryParse('${v['at'] ?? ''}');
    if (ref == null || id is! String || id.isEmpty || at == null) return null;
    return QuranAyahReminder(
      id: id,
      ref: ref,
      at: at.toLocal(),
      createdAt: _date(v['created_at']),
    );
  }
}

/// One entry per ayah, the newest kept; bad entries dropped.
List<T> _readList<T>(
  String? raw,
  T? Function(Object?) read,
  QuranRef Function(T) refOf,
  DateTime Function(T) at,
) {
  if (raw == null || raw.isEmpty) return const [];
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return const [];
  }
  if (decoded is! List) return const [];
  final byRef = <QuranRef, T>{};
  for (final item in decoded) {
    final x = read(item);
    if (x == null) continue;
    final old = byRef[refOf(x)];
    if (old == null || at(x).isAfter(at(old))) byRef[refOf(x)] = x;
  }
  return byRef.values.toList();
}

List<QuranHighlight> quranHighlightsFromJson(String? raw) =>
    _readList(raw, QuranHighlight.fromMap, (h) => h.ref, (h) => h.at);

List<QuranNote> quranNotesFromJson(String? raw) =>
    _readList(raw, QuranNote.fromMap, (n) => n.ref, (n) => n.updatedAt);

List<QuranAyahReminder> quranAyahRemindersFromJson(String? raw) =>
    _readList(raw, QuranAyahReminder.fromMap, (r) => r.ref, (r) => r.createdAt);

String quranHighlightsToJson(List<QuranHighlight> list) =>
    jsonEncode([for (final x in list) x.toJson()]);

String quranNotesToJson(List<QuranNote> list) =>
    jsonEncode([for (final x in list) x.toJson()]);

String quranAyahRemindersToJson(List<QuranAyahReminder> list) =>
    jsonEncode([for (final x in list) x.toJson()]);

/// The quick choices of screen 11.
enum QuranReminderPreset { tomorrow, threeDays, sevenDays, pick }

/// The day a preset means, from [now] (a picked day is given apart).
DateTime quranReminderDay(QuranReminderPreset preset, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return switch (preset) {
    QuranReminderPreset.tomorrow => today.add(const Duration(days: 1)),
    QuranReminderPreset.threeDays => today.add(const Duration(days: 3)),
    QuranReminderPreset.sevenDays => today.add(const Duration(days: 7)),
    QuranReminderPreset.pick => today.add(const Duration(days: 1)),
  };
}

QuranRef? _ref(Map<Object?, Object?> v) {
  final s = _int(v['s']);
  final a = _int(v['a']);
  if (s == null || a == null || s < 1 || a < 1) return null;
  return QuranRef(s, a);
}

int? _int(Object? v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v'));

DateTime _date(Object? v) =>
    DateTime.tryParse('${v ?? ''}')?.toLocal() ?? DateTime(2000);
