import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../../reminders/data/reminder_notification_service.dart';
import '../../../settings/data/settings_repository.dart';
import '../../data/goals_repository.dart';
import '../../data/sync/goals_sync.dart';
import '../../data/weekly_review_settings.dart';
import '../../domain/weekly_review_rules.dart';
import 'goals_providers.dart';

final weeklyReviewSettingsProvider = StreamProvider<WeeklyReviewSettings>((
  ref,
) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(weeklyReviewSettingKey)
      .map(WeeklyReviewSettings.decode);
});

/// The settings now (defaults while loading).
final weeklyReviewSettingsNowProvider = Provider<WeeklyReviewSettings>((ref) {
  return ref.watch(weeklyReviewSettingsProvider).value ??
      const WeeklyReviewSettings();
});

/// Saves the setting; turning the notification on asks for the
/// notification permission.
Future<void> saveWeeklyReviewSettings(
  WidgetRef ref,
  WeeklyReviewSettings settings,
) async {
  final before = ref.read(weeklyReviewSettingsNowProvider);
  if (settings.notify && !before.notify) {
    await ref
        .read(reminderNotificationServiceProvider)
        .requestNotificationPermission();
  }
  await ref
      .read(settingsRepositoryProvider)
      .setSettingValue(weeklyReviewSettingKey, settings.encode());
}

final weeklyReviewsProvider = StreamProvider<List<WeeklyReview>>((ref) {
  return ref.watch(goalsRepositoryProvider).watchReviews();
});

/// The review of each week (by its first day). With two rows for one week a
/// finished one wins, then the newest.
final reviewsByWeekProvider = Provider<Map<DateTime, WeeklyReview>>((ref) {
  final all = ref.watch(weeklyReviewsProvider).value ?? const [];
  final map = <DateTime, WeeklyReview>{};
  for (final review in all) {
    final current = map[review.weekStart];
    if (current == null) {
      map[review.weekStart] = review;
      continue;
    }
    final doneA = review.completedAt != null;
    final doneB = current.completedAt != null;
    if ((doneA && !doneB) ||
        (doneA == doneB && review.updatedAt.isAfter(current.updatedAt))) {
      map[review.weekStart] = review;
    }
  }
  return map;
});

/// The week the review is about today.
final currentReviewWeekProvider = Provider<ReviewWeek>((ref) {
  final today = ref.watch(todayDateProvider);
  final settings = ref.watch(weeklyReviewSettingsNowProvider);
  return reviewWeekFor(today, settings.day);
});

/// True when the user has any goal or task (reached and done ones too).
final usesGoalsProvider = Provider<bool>((ref) {
  final goals = ref.watch(goalsProvider).value ?? const [];
  final tasks = ref.watch(planTasksProvider).value ?? const [];
  return goals.isNotEmpty || tasks.isNotEmpty;
});

/// The review card shows on the review day and the day after, for users of
/// goals or tasks, until that week's review is finished or put away.
final weeklyReviewCardVisibleProvider = Provider<bool>((ref) {
  if (!ref.watch(usesGoalsProvider)) return false;
  final today = ref.watch(todayDateProvider);
  final settings = ref.watch(weeklyReviewSettingsNowProvider);
  if (!isReviewCardDay(today, settings.day)) return false;
  final week = ref.watch(currentReviewWeekProvider);
  final review = ref.watch(reviewsByWeekProvider)[week.start];
  return review == null ||
      (review.completedAt == null && review.dismissedAt == null);
});

/// The goals chosen as focus in the latest finished review of this week or
/// the week before (local goal ids; reached or removed goals are left out).
final focusGoalIdsProvider = Provider<List<String>>((ref) {
  final today = ref.watch(todayDateProvider);
  final settings = ref.watch(weeklyReviewSettingsNowProvider);
  final thisWeek = reviewWeekContaining(today, settings.day);
  final reviews = ref.watch(reviewsByWeekProvider);
  final review = [
    reviews[thisWeek.start],
    reviews[thisWeek.previous.start],
  ].where((r) => r != null && r.completedAt != null).firstOrNull;
  if (review == null) return const [];
  final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
  final byRemote = {
    for (final goal in goals)
      if (goal.completedAt == null) goal.remoteId: goal.id,
  };
  return [
    for (final remoteId in GoalsSyncMapper.focusIds(review.focusGoalIds))
      ?byRemote[remoteId],
  ];
});

/// The summary of one week.
final weeklySummaryProvider = FutureProvider.family<WeeklySummary, ReviewWeek>(
  (ref, week) async {
    final goals = await ref.watch(goalsProvider.future);
    final milestones = await ref.watch(goalMilestonesProvider.future);
    final tasks = await ref.watch(planTasksProvider.future);
    final statuses = await ref
        .watch(goalsRepositoryProvider)
        .blockStatusesBetween(week.start, week.end);
    return weeklySummary(
      week: week,
      goals: goals,
      milestones: milestones,
      tasks: tasks,
      blockStatuses: statuses,
    );
  },
);

/// Set when a notification tap asks for the review; the Goals tab opens it
/// and clears this.
final weeklyReviewOpenPendingProvider =
    NotifierProvider<WeeklyReviewOpenPending, bool>(
      WeeklyReviewOpenPending.new,
    );

class WeeklyReviewOpenPending extends Notifier<bool> {
  @override
  bool build() => false;

  void request() => state = true;

  void clear() => state = false;
}
