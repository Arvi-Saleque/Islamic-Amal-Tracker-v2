import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/focus/domain/focus_timer.dart';

final _t0 = DateTime.utc(2026, 11, 2, 4);
DateTime _at(int minutes, [int seconds = 0]) =>
    _t0.add(Duration(minutes: minutes, seconds: seconds));

void main() {
  group('pomodoro', () {
    test('phases: work, short break, …, long break, last work ends it', () {
      final phases = pomodoroPhases(
        const PomodoroConfig(
          workMinutes: 25,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
          roundsBeforeLong: 2,
          rounds: 3,
        ),
      );
      expect(phases.map((p) => p.kind), [
        FocusPhaseKind.work,
        FocusPhaseKind.shortBreak,
        FocusPhaseKind.work,
        FocusPhaseKind.longBreak,
        FocusPhaseKind.work,
      ]);
      expect(phases.last.end, (25 * 3 + 5 + 15) * 60);
      expect(phases.map((p) => p.round), [1, 1, 2, 2, 3]);
    });

    test('breaks of zero minutes are left out', () {
      final phases = pomodoroPhases(
        const PomodoroConfig(shortBreakMinutes: 0, rounds: 2),
      );
      expect(phases.map((p) => p.kind), [
        FocusPhaseKind.work,
        FocusPhaseKind.work,
      ]);
    });

    test(
      'only work time counts as focus; it finishes after the last round',
      () {
        final timer = FocusTimerState.start(
          id: 'x',
          mode: FocusMode.pomodoro,
          now: _t0,
          pomodoro: const PomodoroConfig(rounds: 2),
        );
        expect(timer.phaseAt(_at(10))!.kind, FocusPhaseKind.work);
        expect(timer.secondsLeft(_at(10)), 15 * 60);
        expect(timer.phaseAt(_at(27))!.kind, FocusPhaseKind.shortBreak);
        expect(timer.focusSeconds(_at(27)), 25 * 60);
        expect(timer.focusSeconds(_at(40)), 35 * 60);
        expect(timer.isFinished(_at(54)), isFalse);
        expect(timer.isFinished(_at(55)), isTrue);
        expect(timer.focusSeconds(_at(90)), 50 * 60);
        expect(timer.sessionPlannedMinutes, 50);
      },
    );

    test('boundaries: each phase end, the last one finishes it', () {
      final timer = FocusTimerState.start(
        id: 'x',
        mode: FocusMode.pomodoro,
        now: _t0,
        pomodoro: const PomodoroConfig(rounds: 2),
      );
      final b = timer.boundaries(_at(10));
      expect(b.map((x) => x.at), [_at(25), _at(30), _at(55)]);
      expect(b[0].next!.kind, FocusPhaseKind.shortBreak);
      expect(b[1].next!.kind, FocusPhaseKind.work);
      expect(b[2].next, isNull);
    });
  });

  group('pause and resume', () {
    test('a pause stops the clock and counts as an interruption', () {
      var timer = FocusTimerState.start(
        id: 'x',
        mode: FocusMode.countdown,
        now: _t0,
        plannedMinutes: 30,
      );
      timer = timer.pause(_at(10));
      expect(timer.isPaused, isTrue);
      expect(timer.boundaries(_at(20)), isEmpty);
      expect(timer.runningSeconds(_at(20)), 10 * 60);
      timer = timer.resume(_at(20));
      expect(timer.runningSeconds(_at(25)), 15 * 60);
      expect(timer.secondsLeft(_at(25)), 15 * 60);
      expect(timer.boundaries(_at(25)).single.at, _at(40));
      expect(timer.interruptions, 1);
      expect(timer.isFinished(_at(39)), isFalse);
      expect(timer.isFinished(_at(40)), isTrue);
      expect(timer.focusSeconds(_at(60)), 30 * 60);
    });

    test('stop freezes the time', () {
      final timer = FocusTimerState.start(
        id: 'x',
        mode: FocusMode.stopwatch,
        now: _t0,
      ).stop(_at(42));
      expect(timer.isFinished(_at(50)), isTrue);
      expect(timer.focusSeconds(_at(90)), 42 * 60);
      expect(timer.boundaries(_at(50)), isEmpty);
    });
  });

  test('block mode ends at the block end, also when paused', () {
    var timer = FocusTimerState.start(
      id: 'x',
      mode: FocusMode.block,
      now: _t0,
      endAt: _at(60),
    );
    expect(timer.sessionPlannedMinutes, 60);
    expect(timer.secondsLeft(_at(15)), 45 * 60);
    timer = timer.pause(_at(20));
    expect(timer.boundaries(_at(30)).single.at, _at(60));
    timer = timer.resume(_at(30));
    expect(timer.isFinished(_at(59)), isFalse);
    expect(timer.isFinished(_at(60)), isTrue);
    expect(timer.focusSeconds(_at(90)), 50 * 60);
  });

  test('a stopwatch counts up', () {
    final timer = FocusTimerState.start(
      id: 'x',
      mode: FocusMode.stopwatch,
      now: _t0,
    );
    expect(timer.secondsLeft(_at(5)), isNull);
    expect(timer.focusSeconds(_at(5, 30)), 330);
    expect(timer.sessionPlannedMinutes, isNull);
  });

  test('the saved state comes back the same', () {
    final timer = FocusTimerState.start(
      id: 'abc',
      mode: FocusMode.pomodoro,
      now: _t0,
      link: const FocusLink(label: 'Math', category: 'study', taskId: 't1'),
      pomodoro: const PomodoroConfig(workMinutes: 50, rounds: 2),
    ).pause(_at(5)).resume(_at(7));
    final back = FocusTimerState.decode(timer.encode())!;
    expect(back.id, 'abc');
    expect(back.mode, FocusMode.pomodoro);
    expect(back.link.label, 'Math');
    expect(back.link.taskId, 't1');
    expect(back.pomodoro, const PomodoroConfig(workMinutes: 50, rounds: 2));
    expect(back.interruptions, 1);
    expect(back.runningSeconds(_at(10)), timer.runningSeconds(_at(10)));
    expect(FocusTimerState.decode('nonsense'), isNull);
  });

  test('written time can be changed for the last 7 days only', () {
    final today = DateTime(2026, 11, 8);
    expect(focusDayEditable(today, today), isTrue);
    expect(focusDayEditable(DateTime(2026, 11, 2), today), isTrue);
    expect(focusDayEditable(DateTime(2026, 11, 1), today), isFalse);
    expect(focusDayEditable(DateTime(2026, 11, 9), today), isFalse);
  });
}
