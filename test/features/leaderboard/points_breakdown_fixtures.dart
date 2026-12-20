import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/application/leaderboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/data/leaderboard_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/leaderboard_period.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/points_breakdown.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/points_rules.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';

/// Thursday of the boards' second week (the week runs Saturday 26 to
/// Friday 1 January).
final fixtureToday = DateTime(2026, 12, 31);

/// A brother's day with every kind of line: takbir-e-ula, jamaat (late in
/// the waqt), masbuq, alone, Isha not marked; half the sunnah; six of the
/// app's amal and one of his own; 320 dhikr; 850 Istighfar and Durood; 30
/// minutes and 4 pages of Quran.
PointsLocalDay fixtureLocalDay({bool female = false}) {
  final prayers = <PointsPrayerInput>[
    const PointsPrayerInput(
      key: 'fajr',
      fard: 'prayed',
      jamaat: 'congregation',
      punctuality: 'on_time',
      sunnahBefore: 'prayed',
    ),
    const PointsPrayerInput(
      key: 'dhuhr',
      fard: 'prayed',
      jamaat: 'congregation',
      punctuality: 'late_within_time',
      sunnahBefore: 'prayed',
      sunnahAfter: 'not_marked',
    ),
    const PointsPrayerInput(
      key: 'asr',
      fard: 'prayed',
      jamaat: 'congregation_masbuq',
    ),
    const PointsPrayerInput(
      key: 'maghrib',
      fard: 'prayed',
      jamaat: 'individual',
      sunnahAfter: 'prayed',
    ),
    const PointsPrayerInput(key: 'isha'),
  ];
  final input = PointsDayInput(
    female: female,
    split: !female,
    prayers: prayers,
    amal: 6,
    dhikr: 320,
    target: 850,
    quran: const [
      PointsQuranInput(unit: 'minutes', value: 30),
      PointsQuranInput(unit: 'pages', value: 4),
    ],
  );
  return PointsLocalDay(
    score: scorePointsDay(input),
    prayers: [
      for (final p in prayers)
        pointsPrayerLine(p, female: female, split: !female),
    ],
    amal: const [
      PointsAmalLine(title: 'মিসওয়াক ব্যবহার', done: true, counts: true),
      PointsAmalLine(title: 'সকালের আজকার', done: true, counts: true),
      PointsAmalLine(title: 'সন্ধ্যার আজকার', done: true, counts: true),
      PointsAmalLine(title: 'আয়াতুল কুরসি', done: true, counts: true),
      PointsAmalLine(title: 'সূরা মুলক', done: true, counts: true),
      PointsAmalLine(title: 'দুহার নামাজ', done: true, counts: true),
      PointsAmalLine(title: 'মায়ের খোঁজ নেওয়া', done: true, counts: false),
    ],
    dhikrTotal: 320,
    istighfar: 600,
    durood: 250,
    quran: const [
      PointsQuranLine(title: 'কুরআন ১০ মিনিট', unit: 'minutes', value: 30),
      PointsQuranLine(title: 'কুরআন পাঠ', unit: 'pages', value: 4),
    ],
  );
}

LeaderboardDay _day(
  DateTime day,
  PointsDayScore s, {
  bool full = false,
  bool perfect = false,
  bool fajr = false,
  bool isFinal = true,
}) => LeaderboardDay(
  day: day,
  points: s.points,
  maxPoints: s.max,
  eligible: s.eligible,
  allFard: s.allFard || full,
  allSunnah: s.allSunnah || full,
  perfect: s.perfect || perfect,
  fajrTakbir: s.fajrTakbir || fajr,
  parts: {
    'fard': s.fard,
    'sunnah': s.sunnah,
    'amal': s.amal,
    'dhikr': s.dhikr,
    'quran': s.quran,
    'target': s.target,
  },
  counts: {'prayers': s.eligible ? 5 : 0, 'sunnah_total': s.eligible ? 6 : 0},
  isFinal: isFinal,
);

PointsDayScore _score(int fardEach, {int amal = 5, int dhikr = 300}) {
  final mark = switch (fardEach) {
    13 => (j: 'congregation', p: 'on_time'),
    11 => (j: 'congregation', p: 'late_within_time'),
    _ => (j: 'individual', p: ''),
  };
  return scorePointsDay(
    PointsDayInput(
      female: false,
      split: true,
      prayers: [
        for (final key in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
          PointsPrayerInput(
            key: key,
            fard: 'prayed',
            jamaat: mark.j,
            punctuality: mark.p,
            sunnahBefore: 'prayed',
            sunnahAfter: 'prayed',
            witr: 'prayed',
          ),
      ],
      amal: amal,
      dhikr: dhikr,
    ),
  );
}

/// The member's days on the server: last week (19 to 25 December, five
/// full days in a row from the 19th) and this week up to the fixture's
/// today (no count for the 29th; today from [fixtureLocalDay]).
List<LeaderboardDay> fixtureServerDays({bool todayMatches = true}) {
  final local = fixtureLocalDay().score;
  return [
    for (var d = 19; d <= 25; d++)
      _day(
        DateTime(2026, 12, d),
        _score(d <= 23 ? 13 : 8, amal: d % 3 + 4),
        full: d <= 23,
        fajr: d.isOdd,
      ),
    _day(DateTime(2026, 12, 26), _score(13), full: true, fajr: true),
    _day(DateTime(2026, 12, 27), _score(11), full: true),
    _day(DateTime(2026, 12, 28), _score(13, amal: 8), full: true, fajr: true),
    _day(DateTime(2026, 12, 30), _score(8, dhikr: 100)),
    _day(
      DateTime(2026, 12, 31),
      todayMatches ? local : _score(8),
      isFinal: false,
    ),
  ];
}

/// A server that answers like 0087 for one member.
class FakePointsRepository implements LeaderboardRepository {
  FakePointsRepository({
    this.gender = PrayerGender.male,
    List<LeaderboardDay>? days,
    this.mode = LeaderboardMode.handle,
  }) : days = days ?? fixtureServerDays();

  final PrayerGender gender;
  final List<LeaderboardDay> days;
  final LeaderboardMode mode;
  int myDaysCalls = 0;

  @override
  Future<LeaderboardStatus> status(PrayerGender? g) async => LeaderboardStatus(
    joined: true,
    gender: gender,
    mode: mode,
    code: 'AB12C',
    handle: 'মুসাফির-২৭',
    bestStreak: 12,
    currentStreak: 8,
    badge: PointsRules.badgeFor(12),
  );

  @override
  Future<void> refreshMe() async {}

  @override
  Future<LeaderboardSummary> summary(
    LeaderboardBoard board,
    DateTime from,
    DateTime to,
  ) async => LeaderboardSummary(
    people: 256,
    me: LeaderboardRow(
      place: board == LeaderboardBoard.fajr ? 8 : 18,
      score: switch (board) {
        LeaderboardBoard.fajr => 3,
        LeaderboardBoard.sisters => 81.5,
        LeaderboardBoard.brothers => 431,
      },
      points: 431,
      provisional: false,
      badge: 10,
      handle: 'মুসাফির-২৭',
      code: 'AB12C',
      isMe: true,
    ),
    top: const [],
  );

  @override
  Future<List<LeaderboardRow>> page(
    LeaderboardBoard board,
    DateTime from,
    DateTime to, {
    int offset = 0,
    int limit = 20,
  }) async => [
    const LeaderboardRow(
      place: 1,
      score: 600,
      points: 600,
      provisional: false,
      badge: 0,
      handle: null,
      code: 'ZZ99X',
      isMe: false,
    ),
  ];

  @override
  Future<List<LeaderboardDay>> myDays(DateTime from, DateTime to) async {
    myDaysCalls++;
    return [
      for (final d in days)
        if (!d.day.isBefore(from) && !d.day.isAfter(to)) d,
    ];
  }

  @override
  Future<LeaderboardStatus> join(PrayerGender gender, LeaderboardMode mode) =>
      status(gender);

  @override
  Future<LeaderboardStatus> setMode(LeaderboardMode mode) => status(gender);

  @override
  Future<void> leave() async {}
}

/// The app with the fake server, a brother (or [gender]) and the fixture's
/// today; [local] is the phone's day for every date.
Widget pointsApp({
  required Widget home,
  AppThemePreset preset = AppThemePreset.iamLight,
  PrayerGender gender = PrayerGender.male,
  FakePointsRepository? repository,
  PointsLocalDay? local,
  Locale locale = const Locale('bn'),
  double textScale = 1,
}) => ProviderScope(
  overrides: [
    leaderboardEnabledProvider.overrideWithValue(true),
    leaderboardSignedInProvider.overrideWithValue(true),
    leaderboardGenderProvider.overrideWithValue(gender),
    todayDateProvider.overrideWithValue(fixtureToday),
    leaderboardRepositoryProvider.overrideWithValue(
      repository ?? FakePointsRepository(gender: gender),
    ),
    leaderboardLocalDayProvider.overrideWith(
      (ref, day) => Stream.value(
        local ?? fixtureLocalDay(female: gender == PrayerGender.female),
      ),
    ),
  ],
  child: MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(preset),
    themeAnimationDuration: Duration.zero,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  ),
);
