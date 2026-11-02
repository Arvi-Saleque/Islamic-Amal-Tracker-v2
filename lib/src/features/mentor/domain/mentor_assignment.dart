// Mentor assignments and comments (phase 6c-1): a mentor sends a task, a
// daily time target or a routine time; it joins the student's plan only
// when the student accepts it. Both sides write short comments.

import 'mentor.dart';

enum MentorAssignmentKind {
  task('task'),
  dailyTarget('daily_target'),
  block('block');

  const MentorAssignmentKind(this.value);

  final String value;

  static MentorAssignmentKind? fromValue(Object? value) {
    for (final k in values) {
      if (k.value == value) return k;
    }
    return null;
  }
}

enum MentorAssignmentStatus {
  sent,
  accepted,
  declined,
  done,
  cancelled;

  static MentorAssignmentStatus fromValue(Object? value) {
    for (final s in values) {
      if (s.name == value) return s;
    }
    return MentorAssignmentStatus.sent;
  }

  bool get isOpen =>
      this == MentorAssignmentStatus.sent ||
      this == MentorAssignmentStatus.accepted;
}

const mentorCommentMaxLength = 300;
const mentorTargetMinMinutes = 15;
const mentorTargetMaxMinutes = 600;

String _dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

class MentorAssignment {
  const MentorAssignment({
    required this.id,
    required this.linkId,
    required this.role,
    required this.kind,
    required this.payload,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String linkId;

  /// The caller's side.
  final MentorRole role;
  final MentorAssignmentKind kind;
  final Map<String, dynamic> payload;
  final MentorAssignmentStatus status;
  final DateTime createdAt;

  String get title =>
      payload['title'] is String ? payload['title'] as String : '';
  String? get note =>
      payload['note'] is String ? payload['note'] as String : null;
  String get category =>
      payload['category'] is String ? payload['category'] as String : 'study';
  int get minutes => payload['minutes'] is int ? payload['minutes'] as int : 0;

  /// Task due day.
  DateTime? get due => payload['due'] is String
      ? DateTime.tryParse(payload['due'] as String)
      : null;

  /// Routine time, minutes after midnight.
  int get start => payload['start'] is int ? payload['start'] as int : 0;
  int get end => payload['end'] is int ? payload['end'] as int : 0;

  /// 1 = Monday … 7 = Sunday.
  Set<int> get weekdays {
    final raw = payload['weekdays'];
    final days = {
      if (raw is List)
        for (final d in raw)
          if (d is int && d >= 1 && d <= 7) d,
    };
    return days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : days;
  }

  /// Whether the payload has what its kind needs.
  bool get isValid => switch (kind) {
    MentorAssignmentKind.task => title.trim().isNotEmpty,
    MentorAssignmentKind.dailyTarget => minutes > 0,
    MentorAssignmentKind.block => title.trim().isNotEmpty && end != start,
  };

  static MentorAssignment? fromJson(Map<String, dynamic> json) {
    final id = json['assignment_id'], link = json['link_id'];
    final kind = MentorAssignmentKind.fromValue(json['kind']);
    if (id is! String || link is! String || kind == null) return null;
    final payload = json['payload'];
    return MentorAssignment(
      id: id,
      linkId: link,
      role: json['role'] == 'mentor' ? MentorRole.mentor : MentorRole.student,
      kind: kind,
      payload: payload is Map
          ? payload.map((k, v) => MapEntry(k.toString(), v))
          : const {},
      status: MentorAssignmentStatus.fromValue(json['status']),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

Map<String, Object> mentorTaskPayload({
  required String title,
  String? note,
  DateTime? due,
}) => {
  'title': title.trim(),
  if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
  if (due != null) 'due': _dateKey(due),
};

Map<String, Object> mentorTargetPayload({
  required String category,
  required int minutes,
}) => {
  'category': category,
  'minutes': minutes.clamp(mentorTargetMinMinutes, mentorTargetMaxMinutes),
};

Map<String, Object> mentorBlockPayload({
  required String title,
  required String category,
  required int start,
  required int end,
  required Set<int> weekdays,
}) => {
  'title': title.trim(),
  'category': category,
  'start': start % 1440,
  'end': end % 1440,
  'weekdays': (weekdays.where((d) => d >= 1 && d <= 7).toList()..sort()),
};

class MentorComment {
  const MentorComment({
    required this.id,
    required this.mine,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final bool mine;
  final String body;
  final DateTime createdAt;

  static MentorComment? fromJson(Map<String, dynamic> json) {
    final id = json['comment_id'], body = json['body'];
    if (id is! String || body is! String) return null;
    return MentorComment(
      id: id,
      mine: json['mine'] == true,
      body: body,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}
