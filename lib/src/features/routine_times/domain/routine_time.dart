import '../../../core/database/database_enums.dart';
import '../../../core/database/routine_time_key.dart';
import '../../day_planner/domain/day_plan.dart';
import '../../day_planner/domain/life_category.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../tracker/presentation/daily_amal/models/amal_time_group.dart';

// The one place that says when each routine time is (see
// docs/notes/time_system_design.md, part 4). The routine page, the Amal
// page's sun path, Home, reminders and smart suggestions all read it.

/// A built-in time's default window, the same for everyone. It is never
/// stored; a user's change is a `plan_blocks` row with `builtin_key`.
class BuiltinRoutineTimeDefault {
  const BuiltinRoutineTimeDefault({
    required this.slot,
    required this.start,
    required this.end,
    this.repeat = const PlanRepeat(),
  });

  final RoutineSlot slot;
  final PlanTimePoint start;
  final PlanTimePoint end;
  final PlanRepeat repeat;
}

/// Prayers take 20 minutes on the timeline (`prayerSpotsFor`), so no
/// default window runs into a prayer.
const builtinRoutineTimeDefaults = <RoutineSlot, BuiltinRoutineTimeDefault>{
  // The night's last third (Bukhari 1145), up to 10 minutes before Fajr.
  RoutineSlot.tahajjud: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.tahajjud,
    start: PlanTimePoint.nightLastThird,
    end: PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -10),
  ),
  RoutineSlot.afterFajr: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.afterFajr,
    start: PlanTimePoint(anchor: PlanAnchor.fajr, minutes: 20),
    end: PlanTimePoint(anchor: PlanAnchor.sunrise, minutes: 0),
  ),
  // Duha (Muslim 720): from 20 minutes after sunrise to 15 minutes before
  // Dhuhr (the time just before noon is not for prayer).
  RoutineSlot.duha: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.duha,
    start: PlanTimePoint(anchor: PlanAnchor.sunrise, minutes: 20),
    end: PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: -15),
  ),
  RoutineSlot.afterDhuhr: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.afterDhuhr,
    start: PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 20),
    end: PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 60),
  ),
  RoutineSlot.afterAsr: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.afterAsr,
    start: PlanTimePoint(anchor: PlanAnchor.asr, minutes: 20),
    end: PlanTimePoint(anchor: PlanAnchor.maghrib, minutes: -10),
  ),
  RoutineSlot.afterMaghrib: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.afterMaghrib,
    start: PlanTimePoint(anchor: PlanAnchor.maghrib, minutes: 20),
    end: PlanTimePoint(anchor: PlanAnchor.isha, minutes: 0),
  ),
  RoutineSlot.afterIsha: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.afterIsha,
    start: PlanTimePoint(anchor: PlanAnchor.isha, minutes: 20),
    end: PlanTimePoint(anchor: PlanAnchor.isha, minutes: 60),
  ),
  RoutineSlot.beforeSleep: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.beforeSleep,
    start: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 22 * 60),
    end: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 22 * 60 + 30),
  ),
  RoutineSlot.friday: BuiltinRoutineTimeDefault(
    slot: RoutineSlot.friday,
    start: PlanTimePoint(anchor: PlanAnchor.sunrise, minutes: 30),
    end: PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 0),
    repeat: PlanRepeat(weekdays: {DateTime.friday}),
  ),
};

/// How long Jumu'ah takes on the timeline (`prayerSpotsFor`), and a normal
/// prayer.
const _jumuahMinutes = 60;
const _prayerMinutes = 20;

/// One routine time: a built-in one (with its default window or the
/// user's change) or the user's own.
class RoutineTime {
  const RoutineTime({
    required this.key,
    required this.start,
    required this.end,
    required this.repeat,
    required this.category,
    this.builtin,
    this.blockId,
    this.pinned = false,
    this.title,
    this.sortOrder = 0,
    this.defaults,
  });

  final RoutineTimeKey key;

  /// A built-in time's default window (the code's, or the half hour before
  /// the own sleep time for "Before sleep").
  final BuiltinRoutineTimeDefault? defaults;

  /// Set for a built-in time.
  final RoutineSlot? builtin;

  /// The `plan_blocks` row: the user's change of a built-in time, or the
  /// user's own time. Null for a built-in time left at its default.
  final String? blockId;

  /// A built-in time the user added to the routine (or changed). The
  /// user's own times are always pinned.
  final bool pinned;

  /// The user's own time's title; a built-in time is named from the
  /// translations.
  final String? title;
  final String category;
  final PlanTimePoint start;
  final PlanTimePoint end;
  final PlanRepeat repeat;
  final int sortOrder;

  bool get isBuiltin => builtin != null;
  bool get isCustom => builtin == null;

  /// "After Dhuhr" starts inside Jumu'ah on a Friday unless moved, so on
  /// Fridays a Dhuhr-tied start inside Jumu'ah moves after it (both ends
  /// move by the same minutes, so its length stays).
  int _fridayShift() {
    if (builtin != RoutineSlot.afterDhuhr) return 0;
    if (start.anchor != PlanAnchor.dhuhr) return 0;
    if (start.minutes < 0 || start.minutes >= _jumuahMinutes) return 0;
    return _jumuahMinutes - _prayerMinutes;
  }

  /// The start and end on [day] (a different window only for "After
  /// Dhuhr" on a Friday).
  (PlanTimePoint, PlanTimePoint) windowOn(DateTime day) {
    final shift = day.weekday == DateTime.friday ? _fridayShift() : 0;
    if (shift == 0) return (start, end);
    PlanTimePoint moved(PlanTimePoint point) => point.anchor == PlanAnchor.dhuhr
        ? PlanTimePoint(anchor: point.anchor, minutes: point.minutes + shift)
        : point;
    return (moved(start), moved(end));
  }

  /// Rules for the day timeline (`buildDayPlan`). A built-in time's rule
  /// id is always `builtin:<key>`, changed or not (a built-in time never
  /// has a day status; its progress is its items'); "After Dhuhr" gets a
  /// second rule, `builtin:after_dhuhr@friday`, when its window moves on
  /// Fridays.
  List<PlanBlockRule> toPlanRules() {
    final id = isBuiltin ? '$builtinRuleIdPrefix${key.value}' : blockId!;
    PlanBlockRule rule(
      String ruleId,
      PlanTimePoint from,
      PlanTimePoint to,
      PlanRepeat days,
    ) => PlanBlockRule(
      id: ruleId,
      title: title ?? '',
      category: category,
      start: from,
      end: to,
      repeat: days,
      sortOrder: sortOrder,
      remoteId: key.customRemoteId,
      builtinKey: builtin?.value,
    );

    final shift = _fridayShift();
    final hasFriday =
        repeat.onDate == null && repeat.weekdays.contains(DateTime.friday);
    if (shift == 0 || !hasFriday) {
      return [rule(id, start, end, repeat)];
    }
    final (fridayStart, fridayEnd) = windowOn(_aFriday);
    final otherDays = {...repeat.weekdays}..remove(DateTime.friday);
    return [
      if (otherDays.isNotEmpty)
        rule(id, start, end, PlanRepeat(weekdays: otherDays)),
      rule(
        '$id@friday',
        fridayStart,
        fridayEnd,
        const PlanRepeat(weekdays: {DateTime.friday}),
      ),
    ];
  }

  /// The time as one rule for the editor (its own window and days; the
  /// Friday move of "After Dhuhr" is not part of what the user edits).
  PlanBlockRule toEditableRule() => PlanBlockRule(
    id: isBuiltin ? '$builtinRuleIdPrefix${key.value}' : blockId!,
    title: title ?? '',
    category: category,
    start: start,
    end: end,
    repeat: repeat,
    sortOrder: sortOrder,
    remoteId: key.customRemoteId,
    builtinKey: builtin?.value,
  );

  /// A built-in time whose window or days differ from its default.
  bool get isChanged {
    final slot = builtin;
    if (slot == null) return false;
    final base = defaults ?? builtinRoutineTimeDefaults[slot]!;
    return start != base.start ||
        end != base.end ||
        repeat.onDate != null ||
        repeat.mask != base.repeat.mask;
  }

  static final _aFriday = DateTime(2026, 10, 30);

  static const builtinRuleIdPrefix = 'builtin:';

  /// Where it sits on the Amal page's sun path: a built-in time by its
  /// prayer, the user's own by the prayer time its start falls in.
  AmalTimeGroup groupOn(PrayerMinutes prayers) {
    final slot = builtin;
    if (slot != null) return AmalTimeGroup.ofSlot(slot);
    final startMinute = prayers.minuteOf(start);
    return amalTimeGroupAt(startMinute % 1440, prayers);
  }
}

/// Tahajjud's default before 2026-11-19 (Fajr -60 to -10). A stored
/// Tahajjud still at it was only added to the routine, not moved, so it
/// reads as the new default and follows the night's last third.
const _oldTahajjudStart = PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -60);

bool _atOldTahajjudDefault(
  PlanBlockRule change,
  BuiltinRoutineTimeDefault base,
) =>
    base.slot == RoutineSlot.tahajjud &&
    change.start == _oldTahajjudStart &&
    change.end == base.end &&
    change.repeat.onDate == null &&
    change.repeat.mask == base.repeat.mask;

/// Every routine time: the built-in ones in day order (the user's change
/// where there is one), then the user's own times. [rules] are
/// `DayPlannerRepository.watchRoutineTimeRules` (live, not archived).
List<RoutineTime> resolveRoutineTimes(List<PlanBlockRule> rules) {
  final changes = <String, PlanBlockRule>{
    for (final rule in rules)
      if (rule.builtinKey != null) rule.builtinKey!: rule,
  };
  final times = <RoutineTime>[];
  final sleep = _sleepRule(rules);
  for (final slot in RoutineSlot.values) {
    var base = builtinRoutineTimeDefaults[slot]!;
    if (slot == RoutineSlot.beforeSleep && sleep != null) {
      base = BuiltinRoutineTimeDefault(
        slot: slot,
        start: _minutesBefore(sleep.start, beforeSleepMinutes),
        end: sleep.start,
      );
    }
    final change = changes[slot.value];
    times.add(
      RoutineTime(
        key: RoutineTimeKey.builtin(slot),
        builtin: slot,
        blockId: change?.id,
        pinned: change != null,
        category: LifeCategoryDefault.ibadah.key,
        start: change == null || _atOldTahajjudDefault(change, base)
            ? base.start
            : change.start,
        end: change?.end ?? base.end,
        repeat: change?.repeat ?? base.repeat,
        defaults: base,
      ),
    );
  }
  for (final rule in rules) {
    if (rule.builtinKey != null) continue;
    times.add(
      RoutineTime(
        key: RoutineTimeKey.custom(rule.remoteId ?? rule.id),
        blockId: rule.id,
        pinned: true,
        title: rule.title,
        category: rule.category,
        start: rule.start,
        end: rule.end,
        repeat: rule.repeat,
        sortOrder: rule.sortOrder,
      ),
    );
  }
  return times;
}

/// The time an item is counted under on the Amal page: the first of its
/// stored times that exists (unknown keys are skipped), or null ("any
/// time").
RoutineTime? firstRoutineTimeOf(String? routineSlot, List<RoutineTime> times) {
  final byKey = {for (final time in times) time.key: time};
  for (final key in RoutineTimeKey.listFromValue(routineSlot)) {
    final time = byKey[key];
    if (time != null) return time;
  }
  return null;
}

/// Every stored time of an item that exists, in stored order without
/// repeats (unknown keys are skipped). Empty = "any time". The Dhikr and
/// Reading pages list an item under each of these.
List<RoutineTime> routineTimesOf(String? routineSlot, List<RoutineTime> times) {
  final byKey = {for (final time in times) time.key: time};
  final seen = <RoutineTimeKey>{};
  return [
    for (final key in RoutineTimeKey.listFromValue(routineSlot))
      if (byKey[key] != null && seen.add(key)) byKey[key]!,
  ];
}

/// [times] in day order for the by-time views: each prayer's built-in
/// times, then the user's own times that start in that prayer's time.
List<RoutineTime> routineTimesInDayOrder(
  List<RoutineTime> times,
  PrayerMinutes prayers,
) => [
  for (final group in AmalTimeGroup.prayers) ...[
    for (final slot in group.slots)
      ...times.where((time) => time.builtin == slot),
    ...times.where((time) => time.isCustom && time.groupOn(prayers) == group),
  ],
];

/// The sun path group of an item ([firstRoutineTimeOf] placed by
/// [RoutineTime.groupOn]).
AmalTimeGroup amalGroupOfItem(
  String? routineSlot,
  List<RoutineTime> times,
  PrayerMinutes prayers,
) =>
    firstRoutineTimeOf(routineSlot, times)?.groupOn(prayers) ??
    AmalTimeGroup.anytime;

/// How long "Before sleep" is when it follows the user's own sleep time.
const beforeSleepMinutes = 30;

/// The user's own repeating time in the sleep category: "Before sleep"
/// (left at its default) takes the [beforeSleepMinutes] before it.
PlanBlockRule? _sleepRule(List<PlanBlockRule> rules) {
  for (final rule in rules) {
    if (rule.builtinKey == null &&
        rule.category == LifeCategoryDefault.sleep.key &&
        rule.repeat.onDate == null) {
      return rule;
    }
  }
  return null;
}

PlanTimePoint _minutesBefore(PlanTimePoint point, int minutes) =>
    point.anchor == PlanAnchor.fixed
    ? PlanTimePoint(
        anchor: PlanAnchor.fixed,
        minutes: (point.minutes - minutes) % 1440,
      )
    : PlanTimePoint(anchor: point.anchor, minutes: point.minutes - minutes);

/// What the routine page lists: the user's own times, built-in times the
/// user added, and built-in times something is in. An empty built-in time
/// is offered in the "new time" sheet instead.
List<RoutineTime> visibleRoutineTimes(
  List<RoutineTime> times,
  Set<RoutineTimeKey> keysInUse,
) => [
  for (final time in times)
    if (time.isCustom || time.pinned || keysInUse.contains(time.key)) time,
];

/// Keys items carry that match no routine time (a deleted own time, or a
/// time from a newer app version). Their items show under "any time" when
/// they have no other time.
Set<RoutineTimeKey> unknownRoutineTimeKeys(
  List<RoutineTime> times,
  Iterable<RoutineTimeKey> keysInUse,
) {
  final known = {for (final time in times) time.key};
  return {
    for (final key in keysInUse)
      if (!known.contains(key)) key,
  };
}

/// The routine time running at [minute] of [day] (the latest-started one if
/// several overlap), or null.
RoutineTime? routineTimeAt(
  List<RoutineTime> times, {
  required DateTime day,
  required int minute,
  required PrayerMinutes yesterday,
  required PrayerMinutes today,
  required PrayerMinutes tomorrow,
}) {
  final byId = <String, RoutineTime>{};
  final rules = <PlanBlockRule>[];
  for (final time in times) {
    for (final rule in time.toPlanRules()) {
      byId[rule.id] = time;
      rules.add(rule);
    }
  }
  final plan = buildDayPlan(
    day: day,
    rules: rules,
    yesterday: yesterday,
    today: today,
    tomorrow: tomorrow,
  );
  final running = plan.blockAt(minute);
  return running == null ? null : byId[running.rule.id];
}
