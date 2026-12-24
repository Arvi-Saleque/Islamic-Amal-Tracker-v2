/// Daily Quran Journey, J0 (docs/notes/quran-journey-j0.md): what the
/// lock-screen reader shows, prepared by the app while it runs and handed to
/// Android as one JSON text.
///
/// The lock-screen reader (native or the small Flutter one) never opens the
/// database or the Quran files: it reads only this snapshot. So it shows
/// nothing of the account (no names, bookmarks, notes, friends or stats),
/// only Quran text and the session's own words.
library;

import 'dart:convert';

import '../../quran/domain/quran_models.dart';

/// Snapshot format version. A reader that finds another version shows the
/// "open the app once" state.
const quranLockSnapshotVersion = 1;

/// One ayah as the lock screen shows it.
class QuranLockAyah {
  const QuranLockAyah({
    required this.ref,
    required this.arabic,
    this.translation,
    required this.surahLabel,
  });

  final QuranRef ref;

  /// Already in the form the chosen font draws well
  /// (`QuranArabicText.displayTextFor`).
  final String arabic;
  final String? translation;

  /// "সূরা আল-বাকারা · ২৫" in the app's language and digits.
  final String surahLabel;

  Map<String, Object?> toJson() => {
    's': ref.surah,
    'a': ref.ayah,
    'ar': arabic,
    if (translation != null && translation!.isNotEmpty) 'tr': translation,
    'l': surahLabel,
  };

  static QuranLockAyah? fromJson(Object? json) {
    if (json is! Map) return null;
    final s = json['s'];
    final a = json['a'];
    final ar = json['ar'];
    if (s is! int || a is! int || ar is! String) return null;
    final tr = json['tr'];
    return QuranLockAyah(
      ref: QuranRef(s, a),
      arabic: ar,
      translation: tr is String && tr.isNotEmpty ? tr : null,
      surahLabel: '${json['l'] ?? '$s:$a'}',
    );
  }
}

/// Colours of the app's theme at the time of the snapshot, as ARGB ints, so
/// the lock screen follows the theme without a colour of its own.
class QuranLockPalette {
  const QuranLockPalette({
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.border,
    required this.dark,
  });

  final int background;
  final int surface;
  final int text;
  final int muted;
  final int accent;
  final int onAccent;
  final int border;
  final bool dark;

  Map<String, Object?> toJson() => {
    'bg': background,
    'surface': surface,
    'text': text,
    'muted': muted,
    'accent': accent,
    'onAccent': onAccent,
    'border': border,
    'dark': dark,
  };

  static QuranLockPalette? fromJson(Object? json) {
    if (json is! Map) return null;
    int? c(String k) => json[k] is int ? json[k] as int : null;
    final bg = c('bg');
    final surface = c('surface');
    final text = c('text');
    final muted = c('muted');
    final accent = c('accent');
    final onAccent = c('onAccent');
    final border = c('border');
    if ([bg, surface, text, muted, accent, onAccent, border].contains(null)) {
      return null;
    }
    return QuranLockPalette(
      background: bg!,
      surface: surface!,
      text: text!,
      muted: muted!,
      accent: accent!,
      onAccent: onAccent!,
      border: border!,
      dark: json['dark'] == true,
    );
  }
}

/// The few words the lock screen needs, in the app's language (the phone's
/// own language may differ).
class QuranLockLabels {
  const QuranLockLabels({
    required this.title,
    required this.start,
    required this.pause,
    required this.resume,
    required this.listen,
    required this.previous,
    required this.next,
    required this.close,
    required this.openApp,
    required this.targetReached,
    required this.minutesLeft,
    required this.digits,
    this.pauseListening = 'Pause',
    this.resumeListening = 'Resume',
    this.later = 'In 10 min',
    this.tapToRead = 'Tap to read',
  });

  /// Bangla or English labels.
  factory QuranLockLabels.forLanguage({required bool bangla}) => bangla
      ? const QuranLockLabels(
          title: 'আজকের কুরআন',
          start: 'শুরু করুন',
          pause: 'থামান',
          resume: 'আবার শুরু',
          listen: 'শুনুন',
          previous: 'আগের',
          next: 'পরের',
          close: 'বন্ধ করুন',
          openApp: 'অ্যাপে খুলুন',
          targetReached: 'আজকের লক্ষ্য পূরণ হয়েছে। আয়াতটা শেষ করে থামুন।',
          minutesLeft: '{m} মিনিট বাকি',
          digits: '০১২৩৪৫৬৭৮৯',
          pauseListening: 'শোনা থামান',
          resumeListening: 'আবার শুনুন',
          later: '১০ মিনিট পরে',
          tapToRead: 'পড়তে কার্ডে চাপুন',
        )
      : const QuranLockLabels(
          title: "Today's Quran",
          start: 'Start',
          pause: 'Pause',
          resume: 'Resume',
          listen: 'Listen',
          previous: 'Previous',
          next: 'Next',
          close: 'Close',
          openApp: 'Open in the app',
          targetReached:
              "Today's goal is reached. Finish this ayah, then stop.",
          minutesLeft: '{m} min left',
          digits: '0123456789',
        );

  final String title;
  final String start;
  final String pause;
  final String resume;
  final String listen;
  final String previous;
  final String next;
  final String close;
  final String openApp;
  final String targetReached;

  /// With `{m}` for the minutes.
  final String minutesLeft;

  /// Ten digits, 0 to 9, of the app's language.
  final String digits;

  /// The listen button while the reader's recitation plays, or is paused.
  final String pauseListening;
  final String resumeListening;

  /// "Remind me in 10 minutes".
  final String later;

  /// On the notification: the card itself opens the reader.
  final String tapToRead;

  Map<String, Object?> toJson() => {
    'title': title,
    'start': start,
    'pause': pause,
    'resume': resume,
    'listen': listen,
    'previous': previous,
    'next': next,
    'close': close,
    'openApp': openApp,
    'targetReached': targetReached,
    'minutesLeft': minutesLeft,
    'digits': digits,
    'pauseListening': pauseListening,
    'resumeListening': resumeListening,
    'later': later,
    'tapToRead': tapToRead,
  };

  static QuranLockLabels fromJson(Object? json, {bool bangla = false}) {
    final base = QuranLockLabels.forLanguage(bangla: bangla);
    if (json is! Map) return base;
    String s(String k, String fallback) =>
        json[k] is String && (json[k] as String).isNotEmpty
        ? json[k] as String
        : fallback;
    return QuranLockLabels(
      title: s('title', base.title),
      start: s('start', base.start),
      pause: s('pause', base.pause),
      resume: s('resume', base.resume),
      listen: s('listen', base.listen),
      previous: s('previous', base.previous),
      next: s('next', base.next),
      close: s('close', base.close),
      openApp: s('openApp', base.openApp),
      targetReached: s('targetReached', base.targetReached),
      minutesLeft: s('minutesLeft', base.minutesLeft),
      digits: s('digits', base.digits).length == 10
          ? s('digits', base.digits)
          : base.digits,
      pauseListening: s('pauseListening', base.pauseListening),
      resumeListening: s('resumeListening', base.resumeListening),
      later: s('later', base.later),
      tapToRead: s('tapToRead', base.tapToRead),
    );
  }

  /// Seconds as m:ss in the language's digits.
  String clock(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final sec = safe % 60;
    return '${number(safe ~/ 60)}:${sec < 10 ? number(0) : ''}${number(sec)}';
  }

  /// [value] in the language's digits.
  String number(int value) {
    final buf = StringBuffer();
    for (final ch in '$value'.codeUnits) {
      final d = ch - 0x30;
      buf.write(d >= 0 && d <= 9 ? digits[d] : String.fromCharCode(ch));
    }
    return buf.toString();
  }
}

/// Everything the lock-screen reader needs.
class QuranLockSnapshot {
  const QuranLockSnapshot({
    required this.ownerId,
    required this.createdAt,
    required this.ayahs,
    required this.startIndex,
    required this.targetSeconds,
    required this.doneSecondsToday,
    required this.dayKey,
    required this.fontFamily,
    this.fontAsset,
    required this.arabicSize,
    required this.translationSize,
    required this.palette,
    required this.labels,
    required this.bangla,
  });

  /// The account the snapshot was made for; '' = a guest. A reader whose
  /// stored owner differs from the app's account drops what it recorded.
  final String ownerId;
  final DateTime createdAt;

  /// The ayahs of today's session and a few after, in order.
  final List<QuranLockAyah> ayahs;

  /// Where to start in [ayahs].
  final int startIndex;
  final int targetSeconds;

  /// Seconds already counted today before this snapshot.
  final int doneSecondsToday;

  /// The app's day the snapshot belongs to ("2026-12-24").
  final String dayKey;

  /// The Flutter font family (the small Flutter reader).
  final String fontFamily;

  /// The font file inside the app's assets ("assets/fonts/Arabic/..."),
  /// for the native reader; null = the phone's own Arabic font.
  final String? fontAsset;
  final double arabicSize;
  final double translationSize;
  final QuranLockPalette palette;
  final QuranLockLabels labels;
  final bool bangla;

  QuranLockAyah? get current =>
      ayahs.isEmpty ? null : ayahs[startIndex.clamp(0, ayahs.length - 1)];

  Map<String, Object?> toJson() => {
    'v': quranLockSnapshotVersion,
    'owner': ownerId,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'ayahs': [for (final a in ayahs) a.toJson()],
    'start': startIndex,
    'targetSeconds': targetSeconds,
    'doneSeconds': doneSecondsToday,
    'day': dayKey,
    'fontFamily': fontFamily,
    if (fontAsset != null) 'fontAsset': fontAsset,
    'arabicSize': arabicSize,
    'translationSize': translationSize,
    'palette': palette.toJson(),
    'labels': labels.toJson(),
    'bn': bangla,
  };

  String encode() => jsonEncode(toJson());

  static QuranLockSnapshot? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (json is! Map || json['v'] != quranLockSnapshotVersion) return null;
    final palette = QuranLockPalette.fromJson(json['palette']);
    final list = json['ayahs'];
    if (palette == null || list is! List) return null;
    final ayahs = [for (final a in list) ?QuranLockAyah.fromJson(a)];
    if (ayahs.isEmpty) return null;
    final bangla = json['bn'] == true;
    final m = json;
    double d(String k, double fallback) =>
        m[k] is num ? (m[k] as num).toDouble() : fallback;
    int i(String k) => m[k] is int ? m[k] as int : 0;
    return QuranLockSnapshot(
      ownerId: '${json['owner'] ?? ''}',
      createdAt:
          DateTime.tryParse('${json['createdAt']}')?.toLocal() ??
          DateTime(2000),
      ayahs: ayahs,
      startIndex: i('start').clamp(0, ayahs.length - 1),
      targetSeconds: i('targetSeconds'),
      doneSecondsToday: i('doneSeconds'),
      dayKey: '${json['day'] ?? ''}',
      fontFamily: '${json['fontFamily'] ?? 'Hafs'}',
      fontAsset: json['fontAsset'] is String
          ? json['fontAsset'] as String
          : null,
      arabicSize: d('arabicSize', 30),
      translationSize: d('translationSize', 17),
      palette: palette,
      labels: QuranLockLabels.fromJson(json['labels'], bangla: bangla),
      bangla: bangla,
    );
  }
}

/// The font file of each Arabic family the reader offers (pubspec.yaml),
/// for the native lock-screen reader, which loads fonts by file.
const quranLockFontAssets = <String, String>{
  'Hafs': 'assets/fonts/Arabic/hafs.18.ttf',
  'Kitab': 'assets/fonts/Arabic/Kitab-Regular.ttf',
  'Noorehuda': 'assets/fonts/Arabic/noorehuda_Regular.ttf',
  'NotoNaskhArabic': 'assets/fonts/Arabic/NotoNaskhArabic-Regular.ttf',
  'ScheherazadeNew': 'assets/fonts/Arabic/ScheherazadeNew-Regular.ttf',
  'AmiriQuran': 'assets/fonts/Arabic/AmiriQuran-Regular.ttf',
  'AmiriQuranColored': 'assets/fonts/Arabic/AmiriQuranColored.ttf',
};

/// What the lock-screen reader records. Android keeps these one per line
/// until the app reads them ([QuranLockBridge.drainEvents]).
enum QuranLockEventKind {
  /// The reader opened ([QuranLockEvent.variant]: native / flutter), with
  /// how long its first screen took.
  opened,

  /// The shown ayah changed.
  position,

  /// A stretch of active reading time ended (pause, close, screen off).
  readSeconds,

  /// Listen was pressed ([QuranLockEvent.ref]).
  listen,

  /// The notification's "remind me in 10 minutes".
  snoozed,

  /// The reader closed.
  closed,

  unknown,
}

class QuranLockEvent {
  const QuranLockEvent({
    required this.kind,
    required this.at,
    this.ref,
    this.seconds,
    this.variant,
    this.millis,
    this.source,
    this.dayKey,
    this.ownerId,
  });

  final QuranLockEventKind kind;
  final DateTime at;
  final QuranRef? ref;
  final int? seconds;
  final String? variant;

  /// opened: milliseconds from the start to the first drawn screen.
  final int? millis;

  /// Where it came from: reader / notification / lockscreen.
  final String? source;
  final String? dayKey;

  /// The snapshot's owner when it was recorded.
  final String? ownerId;

  static QuranLockEvent? parse(String line) {
    final Object? json;
    try {
      json = jsonDecode(line);
    } on FormatException {
      return null;
    }
    if (json is! Map) return null;
    final kind = QuranLockEventKind.values.firstWhere(
      (k) => k.name == (json as Map)['kind'],
      orElse: () => QuranLockEventKind.unknown,
    );
    final at = json['at'];
    final s = json['s'];
    final a = json['a'];
    final m = json;
    int? n(String k) => m[k] is int ? m[k] as int : null;
    return QuranLockEvent(
      kind: kind,
      at: at is int
          ? DateTime.fromMillisecondsSinceEpoch(at)
          : DateTime.fromMillisecondsSinceEpoch(0),
      ref: s is int && a is int ? QuranRef(s, a) : null,
      seconds: n('seconds'),
      variant: json['variant'] is String ? json['variant'] as String : null,
      millis: n('millis'),
      source: json['source'] is String ? json['source'] as String : null,
      dayKey: json['day'] is String ? json['day'] as String : null,
      ownerId: json['owner'] is String ? json['owner'] as String : null,
    );
  }

  /// Every line of [raw] that reads as an event (others are dropped).
  static List<QuranLockEvent> parseLines(String raw) => [
    for (final line in const LineSplitter().convert(raw))
      if (line.trim().isNotEmpty) ?parse(line),
  ];

  @override
  String toString() =>
      '${kind.name}${ref == null ? '' : ' $ref'}'
      '${seconds == null ? '' : ' ${seconds}s'}'
      '${variant == null ? '' : ' $variant'}'
      '${millis == null ? '' : ' ${millis}ms'}'
      '${source == null ? '' : ' ($source)'}';
}
