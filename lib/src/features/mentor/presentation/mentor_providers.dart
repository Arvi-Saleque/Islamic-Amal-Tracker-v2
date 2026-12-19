import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/feature_flags.dart';
import '../../content_filter/domain/content_filter_settings.dart';
import '../../content_filter/presentation/content_filter_providers.dart';
import '../../day_planner/domain/life_category.dart';
import '../../focus/domain/time_stats.dart';
import '../../focus/presentation/focus_timer_controller.dart';
import '../../focus/presentation/time_stats_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../../stats/data/prayer_stats_rules.dart';
import '../../stats/data/stats_models.dart';
import '../../stats/data/stats_repository_provider.dart';
import '../../strict/domain/focus_lock.dart';
import '../../strict/presentation/daily_limits_providers.dart';
import '../../strict/presentation/focus_lock_providers.dart';
import '../../strict/presentation/salah_lock_providers.dart';
import '../../strict/presentation/sleep_lock_providers.dart';
import '../../strict/presentation/strict_widgets.dart';
import '../data/mentor_repository.dart';
import '../domain/mentor.dart';
import 'mentor_unlock.dart';

/// The signed-in user's id, or null.
final mentorUserIdProvider = Provider<String?>((ref) {
  final auth = ref.watch(authNotifierProvider);
  return auth is AuthAuthenticated ? auth.user.id : null;
});

/// The caller's links on both sides; empty when signed out. Invalidate
/// after a change.
final mentorLinksProvider = FutureProvider<List<MentorLink>>((ref) async {
  if (ref.watch(mentorUserIdProvider) == null) return const [];
  return ref.watch(mentorRepositoryProvider).myLinks();
});

final myMentorCodeProvider = FutureProvider<String>((ref) async {
  ref.watch(mentorUserIdProvider);
  return ref.watch(mentorRepositoryProvider).myCode();
});

/// An accepted student's last 7 days, newest first.
final mentorStudentDaysProvider =
    FutureProvider.family<List<MentorDaySummary>, String>((
      ref,
      studentId,
    ) async {
      final today = ref.watch(todayDateProvider);
      final days = await ref
          .watch(mentorRepositoryProvider)
          .studentDays(
            studentId,
            DateTime(today.year, today.month, today.day - 6),
            today,
          );
      return days.reversed.toList();
    });

int _minutes(int seconds) => (seconds / 60).round();

/// [day]'s summary parts, keyed by scope (all of them; the caller keeps
/// what is shared). Nothing personal: no app names, notes or times of day.
final mentorDayPartsProvider =
    FutureProvider.family<Map<String, Map<String, Object>>, DateTime>((
      ref,
      day,
    ) async {
      final parts = <String, Map<String, Object>>{};

      final own = await ref.watch(ownBlocksOfDayProvider(day).future);
      final score = await ref.watch(routineTimeScoreProvider(day).future);
      parts[MentorScope.routine.value] = {
        'blocks': own.blocks.length,
        'blocksDone': own.done,
        'blocksPartial': own.partial,
        if (score.score != null) 'score': (score.score! * 100).round(),
      };

      final sessions = await ref.watch(focusSessionsProvider.future);
      final byCategory =
          focusByDay(sessions)[DateTime(day.year, day.month, day.day)] ??
          const <String, int>{};
      final defaults = {for (final c in LifeCategoryDefault.values) c.key};
      final minutes = <String, int>{};
      for (final e in byCategory.entries) {
        final key = defaults.contains(e.key) ? e.key : 'other';
        minutes[key] = (minutes[key] ?? 0) + e.value;
      }
      final focusSeconds = byCategory.values.fold<int>(0, (a, b) => a + b);
      parts[MentorScope.time.value] = {
        'focusMinutes': _minutes(focusSeconds),
        'studyMinutes': _minutes(minutes[LifeCategoryDefault.study.key] ?? 0),
        'byCategory': {
          for (final e in minutes.entries) e.key: _minutes(e.value),
        },
        if (score.goalMinutes > 0) 'goalMinutes': score.goalMinutes,
      };

      final screen = await ref.watch(screenTimeSummaryProvider(day).future);
      if (screen != null) {
        parts[MentorScope.waste.value] = {
          'minutes': _minutes(screen.wasteMs ~/ 1000),
        };
      }

      final today = ref.watch(todayDateProvider);
      final salahSettings = ref.watch(salahLockSettingsNowProvider);
      final focusSettings = ref.watch(focusLockSettingsNowProvider);
      final sleepSettings = ref.watch(sleepLockSettingsNowProvider);
      final salah = salahSettings.on;
      final focus = focusSettings.on;
      final sleep = sleepSettings.on;
      final limits = ref.watch(dailyLimitSettingsNowProvider);
      final hasCode = ref.watch(hardModeAvailableProvider);
      bool hard(bool on, StrictDifficulty d) =>
          on && d.effective(hasMentorCode: hasCode) == StrictDifficulty.hard;
      final limitsOn = limits.on && limits.hasLimits;
      final unlocks = day.isAtSameMomentAs(today)
          ? await ref.watch(_unlockCountsProvider.future)
          : null;
      // Held back from 4112 (FeatureFlags.contentFilter): report it off.
      final filter = FeatureFlags.contentFilter
          ? ref.watch(contentFilterSettingsNowProvider)
          : const ContentFilterSettings();
      final filterStatus =
          FeatureFlags.contentFilter && day.isAtSameMomentAs(today)
          ? await ref.watch(contentFilterStatusProvider.future)
          : null;
      parts[MentorScope.locks.value] = {
        'on': [salah, focus, sleep, limitsOn].where((on) => on).length,
        'salah': salah,
        'focus': focus,
        'sleep': sleep,
        'limits': limitsOn,
        'hard': [
          hard(salah, salahSettings.difficulty),
          hard(focus, focusSettings.difficulty),
          hard(sleep, sleepSettings.difficulty),
          hard(limitsOn, limits.difficulty),
          hard(filter.anyOn, filter.difficulty),
        ].where((h) => h).length,
        // Content filter: on/off, running, and a count only.
        'filter': filter.anyOn,
        if (filterStatus != null && filter.on)
          'filterRunning': filterStatus.vpnRunning,
        if (filterStatus != null && filter.anyOn)
          'blocked': filterStatus.blockedToday,
        'permissions': ref.watch(strictPermissionsGrantedProvider),
        if (unlocks != null)
          'unlocks': unlocks.values.fold<int>(0, (a, b) => a + b),
      };

      final report = await ref.watch(_dayReportProvider(day).future);
      final countable = countablePrayers(report.prayers);
      parts[MentorScope.ibadah.value] = {
        'percent': (report.summary.overallProgress * 100).round(),
        'prayers': countable.where(isPrayerCompletedForStats).length,
        'prayersTotal': countable.length,
      };
      return parts;
    });

final _unlockCountsProvider = FutureProvider<Map<String, int>>((ref) {
  return ref.watch(salahLockApiProvider).unlockCounts();
});

final _dayReportProvider = StreamProvider.family<DayDetailReport, DateTime>((
  ref,
  day,
) {
  return ref.watch(dayDetailRepositoryProvider).watchDay(day);
});

/// Uploads today's and yesterday's summary while the user shares with a
/// mentor (app root): when the links load, when the summary changes (a
/// few seconds later) and when the app comes back.
final mentorSnapshotSyncProvider = Provider<void>((ref) {
  final links = ref.watch(mentorLinksProvider).value ?? const [];
  final shared = sharedMentorScopes(links);
  if (shared.isEmpty) return;
  final repo = ref.watch(mentorRepositoryProvider);
  final today = ref.watch(todayDateProvider);
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  final sent = <DateTime, String>{};
  Timer? timer;
  ref.onDispose(() => timer?.cancel());

  Future<void> publish(DateTime day) async {
    try {
      final parts = await ref.read(mentorDayPartsProvider(day).future);
      final payload = mentorSnapshotPayload(
        shared: shared,
        routine: parts[MentorScope.routine.value],
        time: parts[MentorScope.time.value],
        waste: parts[MentorScope.waste.value],
        locks: parts[MentorScope.locks.value],
        ibadah: parts[MentorScope.ibadah.value],
      );
      final json = jsonEncode(payload);
      if (sent[day] == json) return;
      await repo.publishSnapshot(day, payload);
      sent[day] = json;
    } catch (error) {
      // Sharing must never block tracking; the next change tries again.
      debugPrint('Mentor summary upload failed: $error');
    }
  }

  void later() {
    timer?.cancel();
    timer = Timer(const Duration(seconds: 20), () => publish(today));
  }

  unawaited(publish(yesterday).then((_) => publish(today)));
  ref.listen(mentorDayPartsProvider(today), (_, next) {
    if (next.hasValue && !next.isLoading) later();
  });
});

// --- Phase 6b: the mentor dashboard ---

final mentorGroupsProvider = FutureProvider<List<MentorGroup>>((ref) async {
  if (ref.watch(mentorUserIdProvider) == null) return const [];
  return ref.watch(mentorRepositoryProvider).groups();
});

/// Days the dashboard shows (today included).
const mentorDashboardDays = 7;

final mentorDashboardProvider =
    FutureProvider<Map<String, List<MentorDaySummary>>>((ref) async {
      if (ref.watch(mentorUserIdProvider) == null) return const {};
      final today = ref.watch(todayDateProvider);
      return ref
          .watch(mentorRepositoryProvider)
          .dashboard(
            DateTime(
              today.year,
              today.month,
              today.day - mentorDashboardDays + 1,
            ),
            today,
          );
    });

/// One accepted student on the dashboard.
class MentorStudentRow {
  const MentorStudentRow({
    required this.link,
    required this.days,
    required this.alerts,
  });

  final MentorLink link;

  /// Newest first.
  final List<MentorDaySummary> days;
  final List<MentorAlert> alerts;

  MentorDaySummary? get latest => days.firstOrNull;
}

final mentorStudentRowsProvider = FutureProvider<List<MentorStudentRow>>((
  ref,
) async {
  final links = await ref.watch(mentorLinksProvider.future);
  final students = [
    for (final link in links)
      if (link.role == MentorRole.mentor && link.isAccepted) link,
  ];
  if (students.isEmpty) return const [];
  final dashboard = await ref.watch(mentorDashboardProvider.future);
  final today = ref.watch(todayDateProvider);
  return [
    for (final link in students)
      () {
        final days = [...?dashboard[link.otherId]]
          ..sort((a, b) => b.day.compareTo(a.day));
        return MentorStudentRow(
          link: link,
          days: days,
          alerts: mentorAlerts(days, today),
        );
      }(),
  ];
});

/// Re-reads everything the mentor pages show.
void refreshMentor(WidgetRef ref) {
  ref.invalidate(mentorLinksProvider);
  ref.invalidate(mentorGroupsProvider);
  ref.invalidate(mentorDashboardProvider);
}
