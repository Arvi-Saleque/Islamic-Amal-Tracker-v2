// Mentor mode (phase 6a): a student shares a daily summary of their own
// progress with a mentor (teacher, ustadh, parent). Nobody watches
// anyone's phone: the student links by the mentor's code, picks what is
// shared and can stop at any time.

/// What a link shares. The server keeps the same names.
enum MentorScope {
  /// Routine blocks done and the routine score, goals.
  routine('routine'),

  /// Time per category and focus time.
  time('time'),

  /// The day's total time-wasting phone time (no app names).
  waste('waste'),

  /// Which locks are on, and "open anyway" counts.
  locks('locks'),

  /// Prayers and amal (the user can turn it off any time).
  ibadah('ibadah');

  const MentorScope(this.value);

  final String value;

  static MentorScope? fromValue(Object? value) {
    for (final scope in values) {
      if (scope.value == value) return scope;
    }
    return null;
  }
}

/// Shared when a student adds a mentor (the user's choice: all of them).
const mentorDefaultScopes = {
  MentorScope.routine,
  MentorScope.time,
  MentorScope.waste,
  MentorScope.locks,
  MentorScope.ibadah,
};

List<String> mentorScopesToJson(Set<MentorScope> scopes) => [
  for (final s in MentorScope.values)
    if (scopes.contains(s)) s.value,
];

Set<MentorScope> mentorScopesFromJson(Object? json) => {
  if (json is List)
    for (final v in json) ?MentorScope.fromValue(v),
};

enum MentorRole { mentor, student }

enum MentorLinkStatus { pending, accepted }

/// One link as the caller sees it: [role] is the caller's side, [other*]
/// the person on the other side.
class MentorLink {
  const MentorLink({
    required this.id,
    required this.role,
    required this.otherId,
    required this.otherEmail,
    required this.otherName,
    required this.status,
    required this.scopes,
    this.groupId,
  });

  final String id;
  final MentorRole role;
  final String otherId;
  final String otherEmail;
  final String? otherName;
  final MentorLinkStatus status;
  final Set<MentorScope> scopes;

  /// The mentor's own group of this student (mentor side only).
  final String? groupId;

  bool get isAccepted => status == MentorLinkStatus.accepted;

  /// Display name, else the e-mail.
  String get otherLabel {
    final name = otherName?.trim();
    return name == null || name.isEmpty ? otherEmail : name;
  }

  static MentorLink? fromJson(Map<String, dynamic> json) {
    final id = json['link_id'];
    final other = json['other_id'];
    if (id is! String || other is! String) return null;
    return MentorLink(
      id: id,
      role: json['role'] == 'mentor' ? MentorRole.mentor : MentorRole.student,
      otherId: other,
      otherEmail: json['other_email'] is String
          ? json['other_email'] as String
          : '',
      otherName: json['other_name'] is String
          ? json['other_name'] as String
          : null,
      status: json['status'] == 'accepted'
          ? MentorLinkStatus.accepted
          : MentorLinkStatus.pending,
      scopes: mentorScopesFromJson(json['scopes']),
      groupId: json['group_id'] is String ? json['group_id'] as String : null,
    );
  }
}

/// The scopes some active student-side link shares (only those parts of
/// the summary are uploaded).
Set<MentorScope> sharedMentorScopes(Iterable<MentorLink> links) => {
  for (final link in links)
    if (link.role == MentorRole.student) ...link.scopes,
};

/// A mentor code as typed: letters and digits only, upper case.
String normalizeMentorCode(String raw) =>
    raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

/// Whether [code] can be a mentor code (8 of the server's characters).
bool isMentorCodeShape(String code) =>
    RegExp(r'^[A-HJ-NP-Z2-9]{8}$').hasMatch(code);

/// The day's summary, keyed by scope; only [shared] scopes are kept.
Map<String, Object> mentorSnapshotPayload({
  required Set<MentorScope> shared,
  Map<String, Object>? routine,
  Map<String, Object>? time,
  Map<String, Object>? waste,
  Map<String, Object>? locks,
  Map<String, Object>? ibadah,
}) => {
  if (shared.contains(MentorScope.routine) && routine != null)
    MentorScope.routine.value: routine,
  if (shared.contains(MentorScope.time) && time != null)
    MentorScope.time.value: time,
  if (shared.contains(MentorScope.waste) && waste != null)
    MentorScope.waste.value: waste,
  if (shared.contains(MentorScope.locks) && locks != null)
    MentorScope.locks.value: locks,
  if (shared.contains(MentorScope.ibadah) && ibadah != null)
    MentorScope.ibadah.value: ibadah,
};

/// A student's day as a mentor sees it (missing scopes are null).
class MentorDaySummary {
  const MentorDaySummary({
    required this.day,
    this.routineScore,
    this.blocksDone,
    this.blocks,
    this.focusMinutes,
    this.studyMinutes,
    this.wasteMinutes,
    this.locksOn,
    this.unlocks,
    this.prayers,
    this.ibadahPercent,
    this.permissions,
    this.hardLocks,
    this.filterOn,
    this.filterRunning,
    this.filterBlocked,
  });

  final DateTime day;

  /// 0..100.
  final int? routineScore;
  final int? blocksDone;
  final int? blocks;
  final int? focusMinutes;
  final int? studyMinutes;
  final int? wasteMinutes;
  final int? locksOn;
  final int? unlocks;

  /// Fard prayers done.
  final int? prayers;

  /// 0..100.
  final int? ibadahPercent;

  /// Usage access and "display over other apps" are given (locks part).
  final bool? permissions;

  /// Locks on in hard mode (phase 6c-2).
  final int? hardLocks;

  /// The content filter is turned on (locks part). Only on/off and a
  /// count are shared, never which sites or searches.
  final bool? filterOn;

  /// The filter was running when the summary was made (today only).
  final bool? filterRunning;

  /// Names and pages the filter blocked that day.
  final int? filterBlocked;

  static int? _int(Object? map, String key) {
    if (map is! Map) return null;
    final v = map[key];
    return v is num ? v.round() : null;
  }

  static bool? _bool(Object? map, String key) {
    if (map is! Map) return null;
    final v = map[key];
    return v is bool ? v : null;
  }

  static MentorDaySummary fromPayload(DateTime day, Map<String, dynamic> p) {
    final routine = p['routine'], time = p['time'], waste = p['waste'];
    final locks = p['locks'], ibadah = p['ibadah'];
    return MentorDaySummary(
      day: day,
      routineScore: _int(routine, 'score'),
      blocksDone: _int(routine, 'blocksDone'),
      blocks: _int(routine, 'blocks'),
      focusMinutes: _int(time, 'focusMinutes'),
      studyMinutes: _int(time, 'studyMinutes'),
      wasteMinutes: _int(waste, 'minutes'),
      locksOn: _int(locks, 'on'),
      unlocks: _int(locks, 'unlocks'),
      prayers: _int(ibadah, 'prayers'),
      ibadahPercent: _int(ibadah, 'percent'),
      hardLocks: _int(locks, 'hard'),
      filterOn: _bool(locks, 'filter'),
      filterRunning: _bool(locks, 'filterRunning'),
      filterBlocked: _int(locks, 'blocked'),
      permissions: locks is Map && locks['permissions'] is bool
          ? locks['permissions'] as bool
          : null,
    );
  }
}

/// A mentor's own group of students (a class, a halaqa).
class MentorGroup {
  const MentorGroup({required this.id, required this.name});

  final String id;
  final String name;

  static MentorGroup? fromJson(Map<String, dynamic> json) {
    final id = json['group_id'], name = json['name'];
    if (id is! String || name is! String) return null;
    return MentorGroup(id: id, name: name);
  }
}

/// Alerts on the mentor dashboard (phase 6b).
enum MentorAlertKind {
  /// No summary for [mentorNoSummaryDays] days or more.
  noSummary,

  /// Routine under [mentorLowRoutinePercent]% for [mentorStreakDays] days.
  lowRoutine,

  /// No study time for [mentorStreakDays] days.
  noStudy,

  /// Fewer locks on than the day before.
  lockOff,

  /// Fewer locks in hard mode than the day before (phase 6c-2).
  hardOff,

  /// Locks are on but their permissions are missing.
  noPermission,

  /// "Open anyway" more than [mentorManyUnlocks] times on a day.
  manyUnlocks,

  /// More than [mentorHighWasteMinutes] minutes of time-wasting on a day.
  highWaste,

  /// The content filter was turned off since the day before, or is on but
  /// not running (another VPN took over, or it was stopped in Settings).
  filterOff,
}

const mentorNoSummaryDays = 2;
const mentorStreakDays = 3;
const mentorLowRoutinePercent = 50;
const mentorManyUnlocks = 5;
const mentorHighWasteMinutes = 120;

class MentorAlert {
  const MentorAlert(this.kind, [this.value]);

  final MentorAlertKind kind;

  /// Days without a summary, unlock count or waste minutes.
  final int? value;
}

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The alerts of one student from their [days] (any order) as of [today].
/// Only shared parts can raise an alert (missing values never do).
List<MentorAlert> mentorAlerts(List<MentorDaySummary> days, DateTime today) {
  final t = _dayOnly(today);
  final byDay = {for (final d in days) _dayOnly(d.day): d};
  final alerts = <MentorAlert>[];
  if (byDay.isEmpty) return alerts;

  final latestDay = byDay.keys.reduce((a, b) => a.isAfter(b) ? a : b);
  final silent = t.difference(latestDay).inDays;
  if (silent >= mentorNoSummaryDays) {
    alerts.add(MentorAlert(MentorAlertKind.noSummary, silent));
  }

  final streak = [
    for (var i = 0; i < mentorStreakDays; i++)
      byDay[DateTime(t.year, t.month, t.day - i)],
  ];
  // Today may not be over: the streak may also end yesterday.
  final streakFromYesterday = [
    for (var i = 1; i <= mentorStreakDays; i++)
      byDay[DateTime(t.year, t.month, t.day - i)],
  ];
  bool all(List<MentorDaySummary?> list, bool Function(MentorDaySummary) f) =>
      list.every((d) => d != null && f(d));
  bool low(MentorDaySummary d) =>
      d.routineScore != null && d.routineScore! < mentorLowRoutinePercent;
  bool noStudy(MentorDaySummary d) =>
      d.studyMinutes != null && d.studyMinutes == 0;
  if (all(streakFromYesterday, low) || all(streak, low)) {
    alerts.add(const MentorAlert(MentorAlertKind.lowRoutine));
  }
  if (all(streakFromYesterday, noStudy) || all(streak, noStudy)) {
    alerts.add(const MentorAlert(MentorAlertKind.noStudy));
  }

  final latest = byDay[latestDay]!;
  if (silent < mentorNoSummaryDays) {
    final before =
        byDay[DateTime(latestDay.year, latestDay.month, latestDay.day - 1)];
    if (latest.locksOn != null &&
        before?.locksOn != null &&
        latest.locksOn! < before!.locksOn!) {
      alerts.add(const MentorAlert(MentorAlertKind.lockOff));
    }
    if (latest.hardLocks != null &&
        before?.hardLocks != null &&
        latest.hardLocks! < before!.hardLocks!) {
      alerts.add(const MentorAlert(MentorAlertKind.hardOff));
    }
    if (latest.permissions == false && (latest.locksOn ?? 0) > 0) {
      alerts.add(const MentorAlert(MentorAlertKind.noPermission));
    }
    if ((latest.unlocks ?? 0) > mentorManyUnlocks) {
      alerts.add(MentorAlert(MentorAlertKind.manyUnlocks, latest.unlocks));
    }
    if ((latest.wasteMinutes ?? 0) > mentorHighWasteMinutes) {
      alerts.add(MentorAlert(MentorAlertKind.highWaste, latest.wasteMinutes));
    }
    final turnedOff = latest.filterOn == false && before?.filterOn == true;
    final stopped = latest.filterOn == true && latest.filterRunning == false;
    if (turnedOff || stopped) {
      alerts.add(const MentorAlert(MentorAlertKind.filterOff));
    }
  }
  return alerts;
}
