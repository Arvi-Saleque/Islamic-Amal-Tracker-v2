import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../routine_times/routine_times_providers.dart';
import '../data/screen_time_api.dart';
import '../domain/screen_time_rules.dart';

final screenTimeApiProvider = Provider<ScreenTimeApi>(
  (ref) => const MethodChannelScreenTimeApi(),
);

/// Whether usage access is granted (re-read with `ref.invalidate` when the
/// app comes back from the settings page).
final screenTimeAccessProvider = FutureProvider<bool>((ref) {
  return ref.watch(screenTimeApiProvider).hasUsageAccess();
});

/// "Not needed" on the card (this phone only).
final screenTimeCardHiddenProvider =
    NotifierProvider<ScreenTimeCardHidden, bool>(ScreenTimeCardHidden.new);

class ScreenTimeCardHidden extends Notifier<bool> {
  @override
  bool build() {
    readScreenTimeCardHidden().then((hidden) {
      if (hidden) state = true;
    });
    return false;
  }

  Future<void> hide() async {
    state = true;
    await writeScreenTimeCardHidden(true);
  }

  Future<void> show() async {
    state = false;
    await writeScreenTimeCardHidden(false);
  }
}

/// The user's app kinds (this phone only).
final appKindOverridesProvider =
    NotifierProvider<AppKindOverrides, Map<String, AppKind>>(
      AppKindOverrides.new,
    );

class AppKindOverrides extends Notifier<Map<String, AppKind>> {
  @override
  Map<String, AppKind> build() {
    readAppKindOverrides().then((value) {
      if (value.isNotEmpty) state = value;
    });
    return const {};
  }

  Future<void> set(String packageName, AppKind kind) async {
    state = {...state, packageName: kind};
    await writeAppKindOverrides(state);
  }
}

final _prayerLogsOfDayProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, day) {
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(day);
    });

/// The windows of [day]: own study / work / skill blocks and the five
/// prayers (start until marked, at most an hour), all up to now.
final screenWindowsProvider =
    FutureProvider.family<List<ScreenWindow>, DateTime>((ref, day) async {
      final now = DateTime.now();
      final midnight = DateTime(day.year, day.month, day.day);
      DateTime at(int minute) => midnight.add(Duration(minutes: minute));
      final windows = <ScreenWindow>[];

      final view = await ref.watch(routineDayViewProvider(day).future);
      for (final block in view.plan.blocks) {
        if (block.carriedOver) continue;
        final time = view.timeOf(block);
        if (time == null || !time.isCustom) continue;
        if (!screenFocusCategories.contains(time.category)) continue;
        final start = at(block.span.start);
        var end = at(block.span.end);
        if (!start.isBefore(now)) continue;
        if (end.isAfter(now)) end = now;
        windows.add(
          ScreenWindow(
            kind: ScreenWindowKind.focusBlock,
            start: start,
            end: end,
          ),
        );
      }

      final prayers = (await ref.watch(
        plannerPrayerDayProvider(day).future,
      )).minutes;
      final logs = await ref.watch(_prayerLogsOfDayProvider(day).future);
      DateTime? markedAt(String name) {
        for (final log in logs) {
          if (log.prayerName == name) return log.completedAt?.toLocal();
        }
        return null;
      }

      final spans = [
        ('fajr', prayers.fajr, prayers.sunrise),
        ('dhuhr', prayers.dhuhr, prayers.asr),
        ('asr', prayers.asr, prayers.maghrib),
        ('maghrib', prayers.maghrib, prayers.isha),
        ('isha', prayers.isha, prayers.isha + screenPrayerWindowMinutes),
      ];
      for (final (name, start, next) in spans) {
        final window = prayerScreenWindow(
          start: at(start),
          nextStart: at(next),
          markedAt: markedAt(name),
          now: now,
        );
        if (window != null) windows.add(window);
      }
      return windows;
    });

/// The phone time summary of [day], or null without access.
final screenTimeSummaryProvider =
    FutureProvider.family<ScreenTimeSummary?, DateTime>((ref, day) async {
      final access = await ref.watch(screenTimeAccessProvider.future);
      if (!access) return null;
      final windows = await ref.watch(screenWindowsProvider(day).future);
      final start = DateTime(day.year, day.month, day.day);
      final end = DateTime(day.year, day.month, day.day + 1);
      final raw = await ref
          .watch(screenTimeApiProvider)
          .queryUsage(start: start, end: end, windows: windows);
      if (raw == null) return null;
      return summarizeScreenTime(
        raw: raw,
        windows: windows,
        overrides: ref.watch(appKindOverridesProvider),
      );
    });
