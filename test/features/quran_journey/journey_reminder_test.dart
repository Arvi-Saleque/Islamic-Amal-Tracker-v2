import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/application/journey_reminder_sync.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_engine.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_reminder_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/quran_journey_reminder_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../quran/quran_fixture.dart';

// Monday 2026-12-28, 08:00.
final _now = DateTime(2026, 12, 28, 8);

const _prayers = PrayerMinutes(
  fajr: 5 * 60 + 15,
  sunrise: 6 * 60 + 35,
  dhuhr: 12 * 60,
  asr: 15 * 60 + 40,
  maghrib: 17 * 60 + 20,
  isha: 18 * 60 + 40,
);

JourneyState _journey({
  JourneyReminderPref pref = const JourneyReminderPref(
    enabled: true,
    minuteOfDay: 21 * 60,
  ),
}) {
  final s = newJourney(
    data: fixtureQuran(),
    id: 'j1',
    accountId: 'a',
    scope: JourneyScope.wholeQuran,
    now: _now.subtract(const Duration(days: 3)),
  );
  return s.copyWith(config: s.config.copyWith(reminder: pref));
}

JourneyReminderPlan _plan(
  JourneyState? s, {
  DateTime? now,
  PrayerMinutes? prayers = _prayers,
  Set<String> handled = const {},
  bool sessionOpen = false,
}) => planJourneyReminders(
  state: s,
  now: now ?? _now,
  prayersOn: (_) => prayers,
  handledDays: handled,
  sessionOpen: sessionOpen,
);

JourneyState _withDay(JourneyState s, String key, int seconds) => s.copyWith(
  days: {
    ...s.days,
    key: JourneyDay(
      dayKey: key,
      goalSeconds: s.config.dailySeconds,
      readSeconds: seconds,
    ),
  },
);

class _FakePlugin implements FlutterLocalNotificationsPlugin {
  final List<int> cancelled = [];
  final List<int> scheduled = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #cancel) {
      cancelled.add(invocation.namedArguments[#id] as int);
      return Future<void>.value();
    }
    if (invocation.memberName == #zonedSchedule) {
      scheduled.add(invocation.namedArguments[#id] as int);
      return Future<void>.value();
    }
    if (invocation.memberName == #resolvePlatformSpecificImplementation) {
      return null;
    }
    return Future<dynamic>.value();
  }
}

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the plan', () {
    test('nothing without a journey, when off, paused or finished', () {
      expect(_plan(null).notices, isEmpty);
      expect(
        _plan(_journey(pref: const JourneyReminderPref())).notices,
        isEmpty,
      );
      final paused = setJourneyPaused(_journey(), true, _now);
      expect(_plan(paused).notices, isEmpty);
      final s = _journey();
      final done = s.copyWith(completedAt: _now);
      expect(_plan(done).notices, isEmpty);
    });

    test('a fixed time rings today and the next two days', () {
      final p = _plan(_journey());
      expect(p.notices.map((n) => n.dayKey), [
        '2026-12-28',
        '2026-12-29',
        '2026-12-30',
      ]);
      expect(p.notices.first.at, DateTime(2026, 12, 28, 21));
      expect(p.notices.first.kind, JourneyReminderKind.main);
      expect(p.notices.first.variant, JourneyReminderVariant.notStarted);
      expect(p.openDays, hasLength(3));
    });

    test('a time already past today is left out', () {
      final p = _plan(_journey(), now: DateTime(2026, 12, 28, 22));
      expect(p.notices.first.dayKey, '2026-12-29');
      // Today is still open for a "later" one.
      expect(p.openDays, contains('2026-12-28'));
    });

    test('only the chosen weekdays', () {
      final p = _plan(
        _journey(
          pref: const JourneyReminderPref(
            enabled: true,
            minuteOfDay: 21 * 60,
            weekdays: [2], // Tuesday
          ),
        ),
      );
      expect(p.notices.map((n) => n.dayKey), ['2026-12-29']);
    });

    test('a day whose target is met gets none, and is not open', () {
      final s = _withDay(_journey(), '2026-12-28', 3 * 60);
      final p = _plan(s);
      expect(p.notices.map((n) => n.dayKey), isNot(contains('2026-12-28')));
      expect(p.openDays, isNot(contains('2026-12-28')));
    });

    test('a started day names what is left', () {
      final s = _withDay(_journey(), '2026-12-28', 70);
      final n = _plan(s).notices.first;
      expect(n.variant, JourneyReminderVariant.partial);
      expect(n.secondsLeft, 3 * 60 - 70);
      // The next day starts fresh: its target, not today's rest.
      final tomorrow = _plan(s).notices[1];
      expect(tomorrow.variant, JourneyReminderVariant.notStarted);
      expect(tomorrow.secondsLeft, 3 * 60);
    });

    test('an answered day gets no more', () {
      final p = _plan(_journey(), handled: {'2026-12-28'});
      expect(p.notices.first.dayKey, '2026-12-29');
    });

    test('a prayer time with its offset; none without prayer times', () {
      final s = _journey(
        pref: const JourneyReminderPref(
          enabled: true,
          prayer: 'maghrib',
          offsetMinutes: 10,
        ),
      );
      expect(_plan(s).notices.first.at, DateTime(2026, 12, 28, 17, 30));
      expect(_plan(s, prayers: null).notices, isEmpty);
    });

    test(
      'the second one after Isha: only when on and well after the first',
      () {
        final early = _journey(
          pref: const JourneyReminderPref(
            enabled: true,
            minuteOfDay: 9 * 60,
            style: 'strong',
            afterIsha: true,
          ),
        );
        final today = _plan(
          early,
        ).notices.where((n) => n.dayKey == '2026-12-28').toList();
        expect(today.map((n) => n.kind), [
          JourneyReminderKind.main,
          JourneyReminderKind.afterIsha,
        ]);
        expect(today.last.at, DateTime(2026, 12, 28, 19, 20));
        // Never louder than gentle.
        expect(today.last.style, 'gentle');
        expect(today.first.style, 'strong');

        // A first reminder right after Isha already covers it.
        final late = _journey(
          pref: const JourneyReminderPref(
            enabled: true,
            minuteOfDay: 19 * 60,
            afterIsha: true,
          ),
        );
        expect(
          _plan(
            late,
          ).notices.where((n) => n.kind == JourneyReminderKind.afterIsha),
          isEmpty,
        );
      },
    );

    test('off by default: no second reminder', () {
      expect(
        _plan(
          _journey(),
        ).notices.where((n) => n.kind == JourneyReminderKind.afterIsha),
        isEmpty,
      );
    });

    test('no reminder minutes away while a session is open', () {
      final p = _plan(
        _journey(),
        now: DateTime(2026, 12, 28, 20, 50),
        sessionOpen: true,
      );
      expect(p.notices.first.dayKey, '2026-12-29');
      final far = _plan(_journey(), sessionOpen: true);
      expect(far.notices.first.dayKey, '2026-12-28');
    });
  });

  group('notices', () {
    test('ids are stable, apart per day and kind, in their own range', () {
      final a = journeyReminderNotificationId(
        '2026-12-28',
        JourneyReminderKind.main,
      );
      expect(
        a,
        journeyReminderNotificationId('2026-12-28', JourneyReminderKind.main),
      );
      final all = {
        for (final d in ['2026-12-28', '2026-12-29'])
          for (final k in JourneyReminderKind.values)
            journeyReminderNotificationId(d, k),
      };
      expect(all, hasLength(6));
      for (final id in all) {
        expect(id >= 0x5b000000 && id < 0x5c000000, isTrue);
      }
    });

    test('"later" ten minutes on, twice a day at most', () {
      final n = _plan(_journey()).notices.first;
      final once = n.later(_now);
      expect(once.at, _now.add(const Duration(minutes: 10)));
      expect(once.kind, JourneyReminderKind.later);
      expect(once.canSnooze, isTrue);
      expect(once.later(_now).canSnooze, isFalse);
    });

    test('the payload keeps everything', () {
      final n = _plan(_withDay(_journey(), '2026-12-28', 70)).notices.first;
      final e = JourneyReminderEntry(n, journeyReminderTexts(n, bangla: true));
      final back = JourneyReminderEntry.fromPayload(e.payload)!;
      expect(back.notice, n);
      expect(back.texts.body, e.texts.body);
      expect(JourneyReminderEntry.fromPayload('quran_ayah:1:1'), isNull);
      expect(JourneyReminderEntry.fromPayload('quran_journey:{'), isNull);
    });

    test('words: the target, or what is left, in Bangla digits', () {
      final fresh = _plan(_journey()).notices.first;
      final t = journeyReminderTexts(fresh, bangla: true);
      expect(t.body, contains('লক্ষ্য ৩ মিনিট'));
      expect(t.read, 'পড়ুন');
      final partial = _plan(
        _withDay(_journey(), '2026-12-28', 70),
      ).notices.first;
      final p = journeyReminderTexts(partial, bangla: true);
      expect(p.body, contains('২ মিনিট বাকি'));
      expect(p.read, 'চালিয়ে যান');
      final en = journeyReminderTexts(partial, bangla: false);
      expect(en.body, startsWith('2 min left today'));
      expect(en.read, 'Continue');
    });

    test('the style picks the app\'s own channel', () {
      expect(journeyReminderChannel('silent'), 'iam_soft_reminders_v7');
      expect(journeyReminderChannel('gentle'), 'iam_gentle_default_v6');
      expect(
        journeyReminderChannel('strong'),
        isNot(journeyReminderChannel('gentle')),
      );
    });
  });

  group('scheduling', () {
    JourneyReminderEntry entry(JourneyReminderNotice n) =>
        JourneyReminderEntry(n, journeyReminderTexts(n, bangla: true));

    Future<void> replace(_FakePlugin plugin, JourneyReminderPlan plan) =>
        replaceJourneyReminderNotices(
          plugin: plugin,
          entries: [for (final n in plan.notices) entry(n)],
          openDays: plan.openDays,
          exactAllowed: false,
          schedule: (call) => call(),
          now: _now,
        );

    test(
      'planning again replaces, and cancels what is no longer wanted',
      () async {
        final plugin = _FakePlugin();
        await replace(plugin, _plan(_journey()));
        expect(plugin.scheduled, hasLength(3));
        expect(plugin.cancelled, isEmpty);

        // Today's target met: today's reminder is cancelled, the rest stay.
        plugin.scheduled.clear();
        await replace(plugin, _plan(_withDay(_journey(), '2026-12-28', 180)));
        expect(plugin.cancelled, [
          journeyReminderNotificationId('2026-12-28', JourneyReminderKind.main),
        ]);
        expect(plugin.scheduled, hasLength(2));

        // Journey removed: everything goes.
        plugin.cancelled.clear();
        await replace(plugin, const JourneyReminderPlan());
        expect(plugin.cancelled, hasLength(2));
      },
    );

    test('a "later" stays while its day is open, and goes when done', () async {
      final plugin = _FakePlugin();
      final n = _plan(_journey()).notices.first;
      final r = await handleQuranJourneyReminderResponse(
        plugin,
        NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: quranJourneyLaterAction,
          payload: entry(n).payload,
        ),
        now: () => _now,
      );
      expect(r, isTrue);
      final laterId = journeyReminderNotificationId(
        '2026-12-28',
        JourneyReminderKind.later,
      );
      expect(plugin.scheduled, [laterId]);

      await replace(plugin, _plan(_journey()));
      expect(plugin.cancelled, isNot(contains(laterId)));

      await replace(plugin, _plan(_withDay(_journey(), '2026-12-28', 180)));
      expect(plugin.cancelled, contains(laterId));
    });

    test(
      'read: the app is asked to open, the day counts as answered',
      () async {
        final plugin = _FakePlugin();
        final n = _plan(_journey()).notices.first;
        JourneyReminderOpen? seen;
        void listen() => seen ??= quranJourneyReminderOpenRequests.value;
        quranJourneyReminderOpenRequests.addListener(listen);
        addTearDown(
          () => quranJourneyReminderOpenRequests.removeListener(listen),
        );
        await handleQuranJourneyReminderResponse(
          plugin,
          NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            actionId: quranJourneyListenAction,
            payload: entry(n).payload,
          ),
        );
        expect(seen?.action, JourneyReminderAction.listen);
        expect(seen?.dayKey, '2026-12-28');
        expect(await journeyReminderHandledDays(), {'2026-12-28'});
        // The day's other reminders are taken away.
        expect(plugin.cancelled, hasLength(JourneyReminderKind.values.length));
        // And no playback started here: the app decides on screen.
        expect(plugin.scheduled, isEmpty);
      },
    );

    test('another notification is not ours', () async {
      final r = await handleQuranJourneyReminderResponse(
        _FakePlugin(),
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          payload: 'quran_ayah:2:255',
        ),
      );
      expect(r, isFalse);
    });
  });

  test('the day key matches the journey\'s days', () {
    expect(journeyDayKey(_now), '2026-12-28');
    expect(const QuranRef(1, 1), const QuranRef(1, 1));
  });
}
