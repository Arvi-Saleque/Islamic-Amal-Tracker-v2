import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_utils.dart';
import '../../../day_planner/domain/plan_block_time.dart';
import '../../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../../routine_times/domain/routine_time.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../daily_amal/models/amal_time_group.dart';

/// What a sun path needs to know about the day shown: the prayer times,
/// the minute it is now (today only), the prayer whose time it is, and the
/// routine times.
class SunPathDay {
  const SunPathDay({
    required this.prayers,
    required this.nowMinute,
    required this.currentGroup,
    required this.times,
  });

  final PrayerMinutes prayers;
  final int? nowMinute;
  final AmalTimeGroup? currentGroup;
  final List<RoutineTime> times;

  double? get sunPosition =>
      nowMinute == null ? null : amalSunPosition(nowMinute!, prayers);
}

/// [SunPathDay] for [date], watched from a widget's build (same sources
/// as the Amal page: fallback prayer times without a location, built-in
/// times at their defaults until the user's changes load).
SunPathDay watchSunPathDay(WidgetRef ref, DateTime date) {
  final day = AppDateUtils.dateOnly(date);
  final isToday = day == ref.watch(todayDateProvider);
  final prayerDay = ref.watch(plannerPrayerDayProvider(day)).value;
  final prayers = prayerDay?.minutes ?? PrayerMinutes.fallback;
  final nowMinute = isToday
      ? plannerMinuteNow(
          ref.watch(minuteTickerProvider),
          prayerDay?.timezone ?? '',
        )
      : null;
  return SunPathDay(
    prayers: prayers,
    nowMinute: nowMinute,
    currentGroup: nowMinute == null
        ? null
        : amalTimeGroupAt(nowMinute, prayers),
    times:
        ref.watch(routineTimesProvider).value ?? resolveRoutineTimes(const []),
  );
}
