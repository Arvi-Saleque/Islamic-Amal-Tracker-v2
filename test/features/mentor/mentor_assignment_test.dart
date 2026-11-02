import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/mentor/domain/mentor.dart';
import 'package:islamic_amal_tracker_v2/src/features/mentor/domain/mentor_assignment.dart';

MentorAssignment _parse(
  String kind,
  Map<String, Object> payload, {
  String status = 'sent',
}) => MentorAssignment.fromJson({
  'assignment_id': 'a1',
  'link_id': 'l1',
  'role': 'student',
  'kind': kind,
  'payload': payload,
  'status': status,
  'created_at': '2026-11-02T10:00:00Z',
})!;

void main() {
  test('task payload and parse', () {
    final p = mentorTaskPayload(
      title: ' Surah Mulk by heart ',
      note: ' ',
      due: DateTime(2026, 11, 9),
    );
    expect(p, {'title': 'Surah Mulk by heart', 'due': '2026-11-09'});
    final a = _parse('task', p);
    expect(a.kind, MentorAssignmentKind.task);
    expect(a.role, MentorRole.student);
    expect(a.title, 'Surah Mulk by heart');
    expect(a.due, DateTime(2026, 11, 9));
    expect(a.note, isNull);
    expect(a.isValid, isTrue);
    expect(a.status, MentorAssignmentStatus.sent);
    expect(a.status.isOpen, isTrue);
  });

  test('daily target clamps; block keeps days in order', () {
    expect(
      mentorTargetPayload(category: 'study', minutes: 5000)['minutes'],
      600,
    );
    expect(mentorTargetPayload(category: 'study', minutes: 1)['minutes'], 15);
    final b = mentorBlockPayload(
      title: 'Hifz',
      category: 'ibadah',
      start: 5 * 60 + 30,
      end: 6 * 60,
      weekdays: {7, 1, 9, 3},
    );
    expect(b['weekdays'], [1, 3, 7]);
    final a = _parse('block', b, status: 'accepted');
    expect(a.start, 330);
    expect(a.end, 360);
    expect(a.weekdays, {1, 3, 7});
    expect(a.isValid, isTrue);
    expect(a.status, MentorAssignmentStatus.accepted);
  });

  test('broken rows and empty values', () {
    expect(
      MentorAssignment.fromJson({
        'assignment_id': 'a',
        'link_id': 'l',
        'kind': 'x',
      }),
      isNull,
    );
    final empty = _parse('block', {'title': ''});
    expect(empty.isValid, isFalse);
    expect(empty.weekdays, {1, 2, 3, 4, 5, 6, 7});
    expect(MentorAssignmentStatus.fromValue('done').isOpen, isFalse);
    expect(
      MentorAssignmentStatus.fromValue('weird'),
      MentorAssignmentStatus.sent,
    );
  });

  test('comments', () {
    final c = MentorComment.fromJson({
      'comment_id': 'c',
      'mine': true,
      'body': 'JazakAllah',
      'created_at': '2026-11-02T10:00:00Z',
    })!;
    expect(c.mine, isTrue);
    expect(c.body, 'JazakAllah');
    expect(MentorComment.fromJson({'body': 'x'}), isNull);
  });
}
