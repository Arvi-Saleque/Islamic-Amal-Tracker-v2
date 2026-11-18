/// The "আজকের রুটিন" home screen widget's data (W4/W5): today's prayers and
/// routine times in time order, each time followed by its amal and dhikr
/// items. Built by the app; the native widget draws it, adds the "now" line
/// itself and sends taps back through the existing widget action queues.
class RoutineWidgetSnapshot {
  const RoutineWidgetSnapshot({
    required this.snapshotDateIso,
    required this.localeCode,
    required this.title,
    required this.nowLabel,
    required this.emptyTitle,
    required this.progressPercent,
    required this.progressLabel,
    required this.rows,
    required this.bgColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.borderColor,
    required this.prayerColor,
  });

  final String snapshotDateIso;
  final String localeCode;
  final String title;

  /// The label of the red "now" line ("এখন").
  final String nowLabel;
  final String emptyTitle;

  /// Done / due of today's prayers and routine items, 0-100.
  final int progressPercent;

  /// [progressPercent] in the app's digits, e.g. "৬২%".
  final String progressLabel;
  final List<RoutineWidgetRow> rows;
  final String bgColor;
  final String primaryTextColor;
  final String secondaryTextColor;
  final String accentColor;
  final String borderColor;
  final String prayerColor;

  Map<String, dynamic> toJson() => {
    'snapshotDateIso': snapshotDateIso,
    'localeCode': localeCode,
    'title': title,
    'nowLabel': nowLabel,
    'emptyTitle': emptyTitle,
    'progressPercent': progressPercent,
    'progressLabel': progressLabel,
    'rows': [for (final row in rows) row.toJson()],
    'bgColor': bgColor,
    'primaryTextColor': primaryTextColor,
    'secondaryTextColor': secondaryTextColor,
    'accentColor': accentColor,
    'borderColor': borderColor,
    'prayerColor': prayerColor,
  };

  factory RoutineWidgetSnapshot.fromJson(Map<String, dynamic> json) =>
      RoutineWidgetSnapshot(
        snapshotDateIso: json['snapshotDateIso'] as String? ?? '',
        localeCode: json['localeCode'] as String? ?? 'en',
        title: json['title'] as String? ?? '',
        nowLabel: json['nowLabel'] as String? ?? '',
        emptyTitle: json['emptyTitle'] as String? ?? '',
        progressPercent: json['progressPercent'] as int? ?? 0,
        progressLabel: json['progressLabel'] as String? ?? '',
        rows: [
          for (final row in json['rows'] as List<dynamic>? ?? const [])
            if (row is Map<String, dynamic>) RoutineWidgetRow.fromJson(row),
        ],
        bgColor: json['bgColor'] as String? ?? '#F7F6F1',
        primaryTextColor: json['primaryTextColor'] as String? ?? '#1F2937',
        secondaryTextColor: json['secondaryTextColor'] as String? ?? '#4B5563',
        accentColor: json['accentColor'] as String? ?? '#E4B007',
        borderColor: json['borderColor'] as String? ?? '#E6E3DA',
        prayerColor: json['prayerColor'] as String? ?? '#E4B007',
      );
}

/// What a row stands for.
abstract final class RoutineWidgetRowKind {
  static const prayer = 'prayer';

  /// A routine time (built-in or the user's own).
  static const time = 'time';
  static const amal = 'amal';
  static const dhikr = 'dhikr';
}

/// The state shown at the end of a row.
abstract final class RoutineWidgetRowState {
  static const open = 'open';
  static const done = 'done';
  static const partial = 'partial';
  static const skipped = 'skipped';
  static const kaza = 'kaza';
  static const missed = 'missed';
  static const excused = 'excused';
}

class RoutineWidgetRow {
  const RoutineWidgetRow({
    required this.kind,
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    required this.timeLabel,
    required this.state,
    required this.stateLabel,
    this.count = 0,
    this.target = 0,
    this.countLabel = '',
    this.slot = '',
    this.slotOwn = false,
    this.dateIso = '',
  });

  final String kind;

  /// Prayer: 'fajr' … 'isha' / 'jumuah'; time: the block rule id; amal and
  /// dhikr: the tracker item's local id (what the widget queues expect).
  final String id;
  final String title;

  /// Minutes from today's 00:00 (items repeat their time's minutes).
  final int start;
  final int end;

  /// Start time in the app's clock format and digits; empty for items.
  final String timeLabel;
  final String state;
  final String stateLabel;

  /// Dhikr only.
  final int count;
  final int target;

  /// "১২/৩৩" for dhikr, "১/৩" for a time with items, else empty.
  final String countLabel;

  /// Amal and dhikr: the routine time's key value (a "+" counts in it).
  final String slot;

  /// Dhikr: [count] and [target] are the time's own (its `slot_targets`),
  /// not the day's (routine review #9).
  final bool slotOwn;

  /// Amal and dhikr of a time carried over past midnight: the day they are
  /// marked on (yyyy-MM-dd, the day before); empty for today (#7).
  final String dateIso;

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'id': id,
    'title': title,
    'start': start,
    'end': end,
    'timeLabel': timeLabel,
    'state': state,
    'stateLabel': stateLabel,
    'count': count,
    'target': target,
    'countLabel': countLabel,
    if (slot.isNotEmpty) 'slot': slot,
    if (slotOwn) 'slotOwn': true,
    if (dateIso.isNotEmpty) 'dateIso': dateIso,
  };

  factory RoutineWidgetRow.fromJson(Map<String, dynamic> json) =>
      RoutineWidgetRow(
        kind: json['kind'] as String? ?? '',
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        start: json['start'] as int? ?? 0,
        end: json['end'] as int? ?? 0,
        timeLabel: json['timeLabel'] as String? ?? '',
        state: json['state'] as String? ?? RoutineWidgetRowState.open,
        stateLabel: json['stateLabel'] as String? ?? '',
        count: json['count'] as int? ?? 0,
        target: json['target'] as int? ?? 0,
        countLabel: json['countLabel'] as String? ?? '',
        slot: json['slot'] as String? ?? '',
        slotOwn: json['slotOwn'] as bool? ?? false,
        dateIso: json['dateIso'] as String? ?? '',
      );
}
