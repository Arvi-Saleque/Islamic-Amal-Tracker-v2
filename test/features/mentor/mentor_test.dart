import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/mentor/domain/mentor.dart';

void main() {
  test('scopes: names, order, unknown dropped, defaults are all', () {
    expect(mentorScopesToJson({MentorScope.ibadah, MentorScope.routine}), [
      'routine',
      'ibadah',
    ]);
    expect(mentorScopesFromJson(['time', 'bogus', 'locks']), {
      MentorScope.time,
      MentorScope.locks,
    });
    expect(mentorScopesFromJson(null), isEmpty);
    expect(mentorDefaultScopes, MentorScope.values.toSet());
  });

  test('links: parse both sides, label, shared scopes', () {
    final asStudent = MentorLink.fromJson({
      'link_id': 'l1',
      'role': 'student',
      'other_id': 'm1',
      'other_email': 'ustadh@x.com',
      'other_name': 'Ustadh A',
      'status': 'accepted',
      'scopes': ['routine', 'waste'],
    })!;
    final asMentor = MentorLink.fromJson({
      'link_id': 'l2',
      'role': 'mentor',
      'other_id': 's1',
      'other_email': 'stu@x.com',
      'other_name': null,
      'status': 'pending',
      'scopes': ['ibadah'],
    })!;
    expect(asStudent.role, MentorRole.student);
    expect(asStudent.isAccepted, isTrue);
    expect(asStudent.otherLabel, 'Ustadh A');
    expect(asMentor.otherLabel, 'stu@x.com');
    expect(asMentor.status, MentorLinkStatus.pending);
    // Only links where I am the student decide what I upload.
    expect(sharedMentorScopes([asStudent, asMentor]), {
      MentorScope.routine,
      MentorScope.waste,
    });
    expect(MentorLink.fromJson({'role': 'mentor'}), isNull);
  });

  test('codes', () {
    expect(normalizeMentorCode(' ftkn-hedh '), 'FTKNHEDH');
    expect(isMentorCodeShape('FTKNHEDH'), isTrue);
    expect(isMentorCodeShape('FTKNHED'), isFalse);
    // 0, 1, I and O are never used.
    expect(isMentorCodeShape('FTKNHED0'), isFalse);
    expect(isMentorCodeShape('ITKNHEDH'), isFalse);
  });

  test('payload keeps only shared parts; summary reads what is there', () {
    final payload = mentorSnapshotPayload(
      shared: {MentorScope.routine, MentorScope.ibadah},
      routine: {'score': 80, 'blocks': 5, 'blocksDone': 4},
      time: {'focusMinutes': 90},
      waste: {'minutes': 30},
      ibadah: {'prayers': 5, 'percent': 70},
    );
    expect(payload.keys, ['routine', 'ibadah']);
    final day = MentorDaySummary.fromPayload(DateTime(2026, 11, 2), {
      'routine': {'score': 80, 'blocks': 5, 'blocksDone': 4},
      'ibadah': {'prayers': 5, 'percent': 70.4},
    });
    expect(day.routineScore, 80);
    expect(day.blocksDone, 4);
    expect(day.prayers, 5);
    expect(day.ibadahPercent, 70);
    expect(day.focusMinutes, isNull);
    expect(day.wasteMinutes, isNull);
  });
}
