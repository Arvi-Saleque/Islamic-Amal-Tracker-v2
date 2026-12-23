import '../../quran/domain/quran_models.dart';
import '../../day_planner/domain/plan_block_time.dart';
import 'journey_engine.dart';
import 'journey_models.dart';

/// Which reminder of a day: the chosen time, the optional soft one after
/// Isha, or a "remind me later".
enum JourneyReminderKind { main, afterIsha, later }

/// What the day looks like when the reminder rings.
enum JourneyReminderVariant {
  /// Nothing read or heard yet that day: the reminder names the target.
  notStarted,

  /// Some time done: the reminder names what is left.
  partial,
}

/// The soft second reminder comes this long after Isha starts.
const journeyAfterIshaDelay = Duration(minutes: 40);

/// The second reminder only rings this long after the first one at least.
const journeyAfterIshaGap = Duration(minutes: 60);

/// "Remind me later" waits this long (the owner, 2026-12-24).
const journeyReminderLater = Duration(minutes: 10);

/// "Remind me later" works this many times a day; after that the button
/// is gone, so one reminder never becomes many.
const journeyReminderLaterLimit = 2;

/// Days planned ahead. The plan is made again on every start, resume,
/// day change and journey change, so three days is plenty.
const journeyReminderDaysAhead = 3;

/// A session about to start (or running) this close to a reminder makes
/// the reminder pointless: it is left out.
const journeyReminderQuietBeforeLive = Duration(minutes: 20);

/// One reminder to schedule.
class JourneyReminderNotice {
  const JourneyReminderNotice({
    required this.journeyId,
    required this.dayKey,
    required this.kind,
    required this.at,
    required this.style,
    required this.variant,
    required this.goalSeconds,
    required this.secondsLeft,
    required this.position,
    this.laterCount = 0,
  });

  final String journeyId;
  final String dayKey;
  final JourneyReminderKind kind;
  final DateTime at;

  /// 'silent', 'gentle' or 'strong'.
  final String style;
  final JourneyReminderVariant variant;
  final int goalSeconds;
  final int secondsLeft;
  final QuranRef position;

  /// How many times "later" was pressed for this day (only on [later]).
  final int laterCount;

  /// Each day and kind has its own id, so planning again replaces a
  /// notification instead of adding one.
  int get id => journeyReminderNotificationId(dayKey, kind);

  bool get canSnooze => laterCount < journeyReminderLaterLimit;

  JourneyReminderNotice later(DateTime now) => JourneyReminderNotice(
    journeyId: journeyId,
    dayKey: dayKey,
    kind: JourneyReminderKind.later,
    at: now.add(journeyReminderLater),
    style: style,
    variant: variant,
    goalSeconds: goalSeconds,
    secondsLeft: secondsLeft,
    position: position,
    laterCount: laterCount + 1,
  );

  Map<String, Object?> toJson() => {
    'j': journeyId,
    'd': dayKey,
    'k': kind.name,
    'at': at.millisecondsSinceEpoch,
    's': style,
    'v': variant.name,
    'g': goalSeconds,
    'l': secondsLeft,
    'p': '${position.surah}:${position.ayah}',
    if (laterCount > 0) 'n': laterCount,
  };

  static JourneyReminderNotice? fromJson(Object? json) {
    if (json is! Map) return null;
    final j = json['j'];
    final d = json['d'];
    final at = json['at'];
    final p = json['p'];
    if (j is! String || d is! String || at is! int || p is! String) {
      return null;
    }
    final parts = p.split(':');
    final surah = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final ayah = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (surah == null || ayah == null) return null;
    final kind = JourneyReminderKind.values
        .where((k) => k.name == json['k'])
        .firstOrNull;
    final variant = JourneyReminderVariant.values
        .where((v) => v.name == json['v'])
        .firstOrNull;
    if (kind == null || variant == null) return null;
    int number(String key) => json[key] is int ? json[key] as int : 0;
    return JourneyReminderNotice(
      journeyId: j,
      dayKey: d,
      kind: kind,
      at: DateTime.fromMillisecondsSinceEpoch(at),
      style: json['s'] is String ? json['s'] as String : 'gentle',
      variant: variant,
      goalSeconds: number('g'),
      secondsLeft: number('l'),
      position: QuranRef(surah, ayah),
      laterCount: number('n'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is JourneyReminderNotice &&
      other.journeyId == journeyId &&
      other.dayKey == dayKey &&
      other.kind == kind &&
      other.at == at &&
      other.style == style &&
      other.variant == variant &&
      other.goalSeconds == goalSeconds &&
      other.secondsLeft == secondsLeft &&
      other.position == position &&
      other.laterCount == laterCount;

  @override
  int get hashCode => Object.hash(
    journeyId,
    dayKey,
    kind,
    at,
    style,
    variant,
    goalSeconds,
    secondsLeft,
    position,
    laterCount,
  );

  @override
  String toString() =>
      'JourneyReminderNotice($dayKey ${kind.name} $at $style ${variant.name} '
      'left $secondsLeft)';
}

/// Ids in their own range (0x5b000000..), apart from every reminder id,
/// the routine nudges, the ayah reminders (0x5c), the iOS dhikr ones
/// (0x5d), the weekly review (0x5e) and the focus timer (0x5f).
int journeyReminderNotificationId(String dayKey, JourneyReminderKind kind) {
  final hash = 'quran_journey|$dayKey|${kind.name}'.codeUnits.fold<int>(
    17,
    (value, unit) => (value * 31 + unit) & 0x00ffffff,
  );
  return 0x5b000000 + hash;
}

/// When the main reminder rings on [day], or null when its prayer time is
/// not known.
DateTime? journeyReminderTimeOn(
  JourneyReminderPref pref,
  DateTime day,
  PrayerMinutes? prayers,
) {
  final start = DateTime(day.year, day.month, day.day);
  final minute = pref.minuteOfDay;
  if (minute != null) return start.add(Duration(minutes: minute));
  final prayer = pref.prayer;
  if (prayer == null || prayers == null) return null;
  final base = _prayerMinute(prayers, prayer);
  if (base == null) return null;
  return start.add(Duration(minutes: base + pref.offsetMinutes));
}

int? _prayerMinute(PrayerMinutes p, String prayer) => switch (prayer) {
  'fajr' => p.fajr,
  'dhuhr' => p.dhuhr,
  'asr' => p.asr,
  'maghrib' => p.maghrib,
  'isha' => p.isha,
  _ => null,
};

/// The journey's reminders as they should be scheduled now, and the days
/// on which a reminder still makes sense ([openDays]: a "later" one of
/// another day, or of a day now done, is cancelled).
class JourneyReminderPlan {
  const JourneyReminderPlan({
    this.notices = const [],
    this.openDays = const {},
  });

  final List<JourneyReminderNotice> notices;
  final Set<String> openDays;
}

/// The journey's reminders for today and the next days, as they should be
/// scheduled now. Pure: the same inputs give the same list.
///
/// A day gets nothing when the journey is paused or finished, the day is
/// not one of the chosen weekdays, the day's target is already met, or
/// the person already answered a reminder that day ([handledDays]). The
/// second reminder after Isha is only added when it is turned on, comes
/// well after the first, and the day is still not done. Past times are
/// left out.
JourneyReminderPlan planJourneyReminders({
  required JourneyState? state,
  required DateTime now,
  required PrayerMinutes? Function(DateTime day) prayersOn,
  Set<String> handledDays = const {},
  int liveSeconds = 0,
  bool sessionOpen = false,
  int daysAhead = journeyReminderDaysAhead,
}) {
  if (state == null) return const JourneyReminderPlan();
  final config = state.config;
  final pref = config.reminder;
  if (!pref.enabled) return const JourneyReminderPlan();
  if (config.status != JourneyStatus.active || state.completedAt != null) {
    return const JourneyReminderPlan();
  }
  final out = <JourneyReminderNotice>[];
  final open = <String>{};
  final today = DateTime(now.year, now.month, now.day);
  final todayKey = journeyDayKey(now);
  for (var i = 0; i < daysAhead; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    final key = journeyDayKey(day);
    if (!pref.weekdays.contains(day.weekday)) continue;
    if (journeyDayPaused(state, key)) continue;
    if (handledDays.contains(key)) continue;
    final record = journeyDayOf(state, key);
    final isToday = key == todayKey;
    final done = record.activeSeconds + (isToday ? liveSeconds : 0);
    final goal = record.goalSeconds;
    if (goal <= 0 || done >= goal) continue;
    open.add(key);
    final left = goal - done;
    final variant = done > 0
        ? JourneyReminderVariant.partial
        : JourneyReminderVariant.notStarted;
    final prayers = prayersOn(day);
    final main = journeyReminderTimeOn(pref, day, prayers);

    bool wanted(DateTime at) {
      if (!at.isAfter(now)) return false;
      // Someone reading right now needs no reminder in a few minutes.
      if (isToday &&
          sessionOpen &&
          at.difference(now) < journeyReminderQuietBeforeLive) {
        return false;
      }
      return true;
    }

    JourneyReminderNotice notice(JourneyReminderKind kind, DateTime at) =>
        JourneyReminderNotice(
          journeyId: config.id,
          dayKey: key,
          kind: kind,
          at: at,
          // The second one is always soft: never louder than gentle.
          style: kind == JourneyReminderKind.afterIsha && pref.style == 'strong'
              ? 'gentle'
              : pref.style,
          variant: variant,
          goalSeconds: goal,
          secondsLeft: left,
          position: state.position,
        );

    if (main != null && wanted(main)) {
      out.add(notice(JourneyReminderKind.main, main));
    }
    if (pref.afterIsha && prayers != null) {
      final isha = DateTime(
        day.year,
        day.month,
        day.day,
      ).add(Duration(minutes: prayers.isha)).add(journeyAfterIshaDelay);
      final farFromMain =
          main == null || isha.difference(main) >= journeyAfterIshaGap;
      final sameDay = isha.day == day.day;
      if (farFromMain && sameDay && wanted(isha)) {
        out.add(notice(JourneyReminderKind.afterIsha, isha));
      }
    }
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  return JourneyReminderPlan(notices: out, openDays: open);
}
