import 'plan_block_time.dart';

/// A block as the planner needs it (mapped from the `plan_blocks` row).
class PlanBlockRule {
  const PlanBlockRule({
    required this.id,
    required this.title,
    required this.category,
    required this.start,
    required this.end,
    required this.repeat,
    this.note,
    this.sortOrder = 0,
    this.remoteId,
    this.builtinKey,
  });

  final String id;
  final String title;
  final String? note;
  final String category;
  final PlanTimePoint start;
  final PlanTimePoint end;
  final PlanRepeat repeat;
  final int sortOrder;

  /// The row's sync id (null for a block that is not a stored row).
  final String? remoteId;

  /// The built-in routine time (a `RoutineSlot` value) this block is, or
  /// changes; null for the user's own blocks.
  final String? builtinKey;
}

/// Done / partial / skipped, stored in `block_day_statuses.status`.
enum BlockDayState {
  done('done'),
  partial('partial'),
  skipped('skipped');

  const BlockDayState(this.value);

  final String value;

  static BlockDayState? fromValue(String? value) {
    for (final state in BlockDayState.values) {
      if (state.value == value) return state;
    }
    return null;
  }
}

/// One block on the timeline of a day.
class PlannedBlock {
  const PlannedBlock({
    required this.rule,
    required this.span,
    required this.statusDay,
    required this.overlappingPrayers,
    this.carriedOver = false,
  });

  final PlanBlockRule rule;

  /// Minutes after the shown day's 00:00. A block carried over from the
  /// night before starts at 0 or later and ends where it really ends.
  final PlanBlockSpan span;

  /// The day the block belongs to (its status is stored for this day). The
  /// day before for a block carried over past midnight.
  final DateTime statusDay;

  /// Prayers of the shown day the block runs into.
  final List<String> overlappingPrayers;

  /// Started the day before and runs past midnight into the shown day.
  final bool carriedOver;
}

/// Everything the "my day" timeline shows for [day].
class DayPlan {
  const DayPlan({
    required this.day,
    required this.prayers,
    required this.blocks,
  });

  final DateTime day;
  final List<PrayerSpot> prayers;
  final List<PlannedBlock> blocks;

  /// The block running at [minute] (minutes after 00:00), the latest-started
  /// one if several overlap.
  PlannedBlock? blockAt(int minute) {
    PlannedBlock? running;
    for (final block in blocks) {
      if (block.span.contains(minute)) running = block;
    }
    return running;
  }

  /// The first block starting after [minute] (blocks carried over from the
  /// night before never count; they started yesterday).
  PlannedBlock? nextAfter(int minute) {
    for (final block in blocks) {
      if (!block.carriedOver && block.span.start > minute) return block;
    }
    return null;
  }
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Lays out [rules] on [day]. [yesterday], [today] and [tomorrow] are the
/// prayer times of the day before, the day and the day after; blocks of the
/// day before that run past midnight show at the top of [day].
DayPlan buildDayPlan({
  required DateTime day,
  required List<PlanBlockRule> rules,
  required PrayerMinutes yesterday,
  required PrayerMinutes today,
  required PrayerMinutes tomorrow,
}) {
  final date = _dateOnly(day);
  final previous = DateTime(date.year, date.month, date.day - 1);
  final spots = prayerSpotsFor(
    today,
    isFriday: date.weekday == DateTime.friday,
  );
  final blocks = <PlannedBlock>[];

  for (final rule in rules) {
    if (rule.repeat.occursOn(previous)) {
      final span = resolvePlanBlockSpan(
        start: rule.start,
        end: rule.end,
        today: yesterday,
        tomorrow: today,
      );
      if (span.end > 1440) {
        final carried = PlanBlockSpan(
          span.start > 1440 ? span.start - 1440 : 0,
          span.end - 1440,
        );
        blocks.add(
          PlannedBlock(
            rule: rule,
            span: carried,
            statusDay: previous,
            overlappingPrayers: prayersOverlapping(carried, spots),
            carriedOver: true,
          ),
        );
      }
    }
    if (rule.repeat.occursOn(date)) {
      final span = resolvePlanBlockSpan(
        start: rule.start,
        end: rule.end,
        today: today,
        tomorrow: tomorrow,
      );
      blocks.add(
        PlannedBlock(
          rule: rule,
          span: span,
          statusDay: date,
          overlappingPrayers: prayersOverlapping(span, spots),
        ),
      );
    }
  }

  blocks.sort((a, b) {
    final byStart = a.span.start.compareTo(b.span.start);
    if (byStart != 0) return byStart;
    final byEnd = a.span.end.compareTo(b.span.end);
    if (byEnd != 0) return byEnd;
    return a.rule.sortOrder.compareTo(b.rule.sortOrder);
  });
  return DayPlan(day: date, prayers: spots, blocks: blocks);
}
