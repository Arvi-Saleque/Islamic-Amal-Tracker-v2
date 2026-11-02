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
  });

  final String id;
  final MentorRole role;
  final String otherId;
  final String otherEmail;
  final String? otherName;
  final MentorLinkStatus status;
  final Set<MentorScope> scopes;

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

  static int? _int(Object? map, String key) {
    if (map is! Map) return null;
    final v = map[key];
    return v is num ? v.round() : null;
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
    );
  }
}
