import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/locale_controller.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../../reminders/data/weekly_review_notifications.dart';
import '../data/weekly_review_settings.dart';
import 'providers/goals_providers.dart';
import 'providers/weekly_review_providers.dart';

/// The weekly review notifications to schedule now.
final weeklyReviewPlanProvider = FutureProvider<List<WeeklyReviewNotice>>((
  ref,
) async {
  final settings = await ref.watch(weeklyReviewSettingsProvider.future);
  await ref.watch(goalsProvider.future);
  await ref.watch(planTasksProvider.future);
  await ref.watch(weeklyReviewsProvider.future);
  final usesGoals = ref.watch(usesGoalsProvider);
  if (!settings.notify || !usesGoals) return const [];
  ref.watch(localeControllerProvider);
  // Sets the device time zone that `tz.local` stands for.
  await ref.read(reminderNotificationServiceProvider).initialize();
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final closed = {
    for (final entry in ref.watch(reviewsByWeekProvider).entries)
      if (entry.value.completedAt != null || entry.value.dismissedAt != null)
        entry.key,
  };
  return planWeeklyReviewNotices(
    settings: settings,
    now: DateTime.now(),
    usesGoals: usesGoals,
    closedWeeks: closed,
    title: l10n.weeklyReviewNotificationTitle,
    body: l10n.weeklyReviewNotificationBody,
  );
});

/// Keeps this phone's scheduled weekly review notifications equal to the
/// plan (watched by the app root once onboarding is done).
final weeklyReviewSyncProvider = Provider<void>((ref) {
  var running = false;
  List<WeeklyReviewNotice>? waiting;

  Future<void> apply(List<WeeklyReviewNotice> plan) async {
    if (running) {
      waiting = plan;
      return;
    }
    running = true;
    try {
      var next = plan;
      while (true) {
        final service = ref.read(reminderNotificationServiceProvider);
        await service.initialize();
        final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
        final channel = ReminderNotificationChannelLabels.fromL10n(l10n);
        await replaceWeeklyReviewNotices(
          plugin: service.plugin,
          notices: next,
          channelName: channel.gentleName,
          channelDescription: channel.gentleDescription,
          exactAllowed: await service.checkExactAlarmPermission(),
          schedule: service.schedulePluginNotification,
        );
        final again = waiting;
        if (again == null) break;
        waiting = null;
        next = again;
      }
    } catch (error) {
      debugPrint('Weekly review notification sync failed: $error');
    } finally {
      running = false;
    }
  }

  ref.listen(weeklyReviewPlanProvider, (_, next) {
    final plan = next.value;
    if (plan != null && !next.isLoading) unawaited(apply(plan));
  }, fireImmediately: true);
});

/// Opens the routine page's Goals tab and the review when the weekly review
/// notification is tapped.
class WeeklyReviewOpenListener extends ConsumerStatefulWidget {
  const WeeklyReviewOpenListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<WeeklyReviewOpenListener> createState() =>
      _WeeklyReviewOpenListenerState();
}

class _WeeklyReviewOpenListenerState
    extends ConsumerState<WeeklyReviewOpenListener> {
  static int _handled = 0;

  @override
  void initState() {
    super.initState();
    weeklyReviewOpenRequests.addListener(_open);
    if (weeklyReviewOpenRequests.value != _handled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
  }

  @override
  void dispose() {
    weeklyReviewOpenRequests.removeListener(_open);
    super.dispose();
  }

  void _open() {
    final requested = weeklyReviewOpenRequests.value;
    if (!mounted || requested == _handled) return;
    _handled = requested;
    ref.read(routinePageTabProvider.notifier).show(RoutinePageTab.goals);
    ref.read(weeklyReviewOpenPendingProvider.notifier).request();
    GoRouter.of(context).go('/routines');
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
