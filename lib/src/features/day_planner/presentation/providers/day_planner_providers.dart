import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../data/day_planner_repository.dart';
import '../../domain/day_plan.dart';
import '../../domain/plan_block_time.dart';

export '../../data/planner_clock.dart';

/// The day shown on the My Day screen; null means today.
final plannerSelectedDayProvider =
    NotifierProvider<PlannerSelectedDayController, DateTime?>(
      PlannerSelectedDayController.new,
    );

class PlannerSelectedDayController extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void show(DateTime? day) {
    state = day == null ? null : DateTime(day.year, day.month, day.day);
  }
}

/// The day the screen shows, resolved against today.
final plannerShownDayProvider = Provider<DateTime>((ref) {
  return ref.watch(plannerSelectedDayProvider) ?? ref.watch(todayDateProvider);
});

final plannerRulesProvider = StreamProvider<List<PlanBlockRule>>((ref) {
  return ref.watch(dayPlannerRepositoryProvider).watchRules();
});

/// User categories, archived ones included (old blocks still use them).
final plannerCustomCategoriesProvider = StreamProvider<List<LifeCategory>>((
  ref,
) {
  return ref
      .watch(dayPlannerRepositoryProvider)
      .watchCustomCategories(includeArchived: true);
});

/// Prayer minutes of one day, or the fallback when no location is set.
class PlannerPrayerDay {
  const PlannerPrayerDay({
    required this.minutes,
    required this.estimated,
    required this.timezone,
  });

  final PrayerMinutes minutes;
  final bool estimated;
  final String timezone;
}

final plannerPrayerDayProvider =
    FutureProvider.family<PlannerPrayerDay, DateTime>((ref, day) async {
      final result = await ref.watch(prayerTimesProvider(day).future);
      if (result == null) {
        return const PlannerPrayerDay(
          minutes: PrayerMinutes.fallback,
          estimated: true,
          timezone: '',
        );
      }
      return PlannerPrayerDay(
        minutes: PrayerMinutes.fromDaily(result.times),
        estimated: false,
        timezone: result.times.timezone,
      );
    });

class PlannerDayView {
  const PlannerDayView({
    required this.plan,
    required this.estimated,
    required this.timezone,
  });

  final DayPlan plan;
  final bool estimated;
  final String timezone;
}

final plannerDayViewProvider = FutureProvider.family<PlannerDayView, DateTime>((
  ref,
  day,
) async {
  final rules = await ref.watch(plannerRulesProvider.future);
  final previous = DateTime(day.year, day.month, day.day - 1);
  final next = DateTime(day.year, day.month, day.day + 1);
  final yesterday = await ref.watch(plannerPrayerDayProvider(previous).future);
  final today = await ref.watch(plannerPrayerDayProvider(day).future);
  final tomorrow = await ref.watch(plannerPrayerDayProvider(next).future);
  return PlannerDayView(
    plan: buildDayPlan(
      day: day,
      rules: rules,
      yesterday: yesterday.minutes,
      today: today.minutes,
      tomorrow: tomorrow.minutes,
    ),
    estimated: today.estimated,
    timezone: today.timezone,
  );
});

/// Statuses of the day and the day before (for blocks carried over from
/// last night), keyed by [DayPlannerRepository.statusKey].
final plannerStatusesProvider =
    StreamProvider.family<Map<String, BlockDayState>, DateTime>((ref, day) {
      return ref.watch(dayPlannerRepositoryProvider).watchStatuses([
        day,
        DateTime(day.year, day.month, day.day - 1),
      ]);
    });
