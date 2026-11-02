import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/mentor/domain/mentor.dart';

void main() {
  final today = DateTime(2026, 11, 10);
  DateTime ago(int days) => DateTime(2026, 11, 10 - days);

  MentorDaySummary day(
    int daysAgo, {
    int? routine,
    int? study,
    int? locksOn,
    bool? permissions,
    int? unlocks,
    int? waste,
  }) => MentorDaySummary(
    day: ago(daysAgo),
    routineScore: routine,
    studyMinutes: study,
    locksOn: locksOn,
    permissions: permissions,
    unlocks: unlocks,
    wasteMinutes: waste,
  );

  Set<MentorAlertKind> kinds(List<MentorDaySummary> days) => {
    for (final a in mentorAlerts(days, today)) a.kind,
  };

  test('nothing shared yet: no alerts; a fine week: none', () {
    expect(mentorAlerts(const [], today), isEmpty);
    expect(
      kinds([
        for (var i = 0; i < 7; i++)
          day(i, routine: 80, study: 60, locksOn: 2, permissions: true),
      ]),
      isEmpty,
    );
  });

  test('silent for two days', () {
    final alerts = mentorAlerts([day(2, routine: 90), day(3)], today);
    expect(alerts.single.kind, MentorAlertKind.noSummary);
    expect(alerts.single.value, 2);
    expect(kinds([day(1, routine: 90)]), isEmpty);
  });

  test('low routine or no study three days in a row (today may be open)', () {
    expect(
      kinds([day(0, routine: 10), day(1, routine: 40), day(2, routine: 30)]),
      contains(MentorAlertKind.lowRoutine),
    );
    // Yesterday back three days, today not in yet.
    expect(
      kinds([day(1, routine: 40), day(2, routine: 30), day(3, routine: 20)]),
      contains(MentorAlertKind.lowRoutine),
    );
    // A gap breaks the streak; a good day too.
    expect(
      kinds([day(0, routine: 10), day(2, routine: 30), day(3, routine: 20)]),
      isNot(contains(MentorAlertKind.lowRoutine)),
    );
    expect(
      kinds([day(0, study: 0), day(1, study: 0), day(2, study: 0)]),
      contains(MentorAlertKind.noStudy),
    );
    expect(
      kinds([day(0, study: 0), day(1, study: 20), day(2, study: 0)]),
      isNot(contains(MentorAlertKind.noStudy)),
    );
  });

  test('locks, unlocks and waste on the latest day', () {
    final alerts = mentorAlerts([
      day(0, locksOn: 1, permissions: false, unlocks: 7, waste: 150),
      day(1, locksOn: 3, permissions: true),
    ], today);
    final byKind = {for (final a in alerts) a.kind: a};
    expect(byKind.keys, {
      MentorAlertKind.lockOff,
      MentorAlertKind.noPermission,
      MentorAlertKind.manyUnlocks,
      MentorAlertKind.highWaste,
    });
    expect(byKind[MentorAlertKind.manyUnlocks]!.value, 7);
    expect(byKind[MentorAlertKind.highWaste]!.value, 150);
    // No locks on: a missing permission does not matter.
    expect(
      kinds([day(0, locksOn: 0, permissions: false)]),
      isNot(contains(MentorAlertKind.noPermission)),
    );
  });

  test('group and link group parse', () {
    expect(
      MentorGroup.fromJson({'group_id': 'g', 'name': 'Hifz'})!.name,
      'Hifz',
    );
    expect(MentorGroup.fromJson({'name': 'x'}), isNull);
    final link = MentorLink.fromJson({
      'link_id': 'l',
      'role': 'mentor',
      'other_id': 's',
      'status': 'accepted',
      'scopes': <String>[],
      'group_id': 'g',
    })!;
    expect(link.groupId, 'g');
    final summary = MentorDaySummary.fromPayload(today, {
      'locks': {'on': 2, 'permissions': false},
    });
    expect(summary.permissions, isFalse);
    expect(summary.locksOn, 2);
  });
}
