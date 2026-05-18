import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../prayer/presentation/widgets/prayer_helpers.dart';
import '../../../tracker/presentation/dhikr/widgets/dhikr_helpers.dart';
import '../../presentation/providers/today_dashboard_providers.dart';
import '../models/home_dashboard_data.dart';

// ─── Prayer summary ───────────────────────────────────────────────────────────

final homePrayerSummaryProvider = Provider<AsyncValue<HomePrayerSummary>>((
  ref,
) {
  final logsAsync = ref.watch(todayPrayerLogsProvider);
  return logsAsync.whenData((logs) {
    final sorted = sortPrayerLogs(logs);
    final completed = sorted.where(isPrayerCompleted).length;
    final prayers = sorted.map((log) {
      final status = displayStatusForLog(log);
      return HomePrayerItem(
        name: log.isJumuah ? 'Jumuah' : _prayerDisplayName(log.prayerName),
        status: status.value,
        isJumuah: log.isJumuah,
      );
    }).toList();
    return HomePrayerSummary(
      completed: completed,
      total: sorted.length,
      prayers: prayers,
    );
  });
});

String _prayerDisplayName(String prayerName) {
  return switch (prayerName) {
    'fajr' => 'Fajr',
    'dhuhr' => 'Dhuhr',
    'asr' => 'Asr',
    'maghrib' => 'Maghrib',
    'isha' => 'Isha',
    _ => prayerName,
  };
}

// ─── Amal summary ─────────────────────────────────────────────────────────────

final homeAmalSummaryProvider = Provider<AsyncValue<HomeAmalSummary>>((ref) {
  final itemsAsync = ref.watch(todayAmalItemsProvider);
  final logsAsync = ref.watch(todayAmalLogsProvider);

  return itemsAsync.whenData((items) {
    final logs = logsAsync.asData?.value ?? <DailyAmalLog>[];
    final logMap = {for (final l in logs) l.trackerItemId: l};

    final completed = items
        .where((i) => logMap[i.id]?.isCompleted ?? false)
        .length;

    final topItems = items.take(3).map((item) {
      final done = logMap[item.id]?.isCompleted ?? false;
      return HomeAmalItem(name: item.title, isDone: done);
    }).toList();

    return HomeAmalSummary(
      completed: completed,
      total: items.length,
      topItems: topItems,
    );
  });
});

// ─── Dhikr summary ────────────────────────────────────────────────────────────

final homeDhikrSummaryProvider = Provider<AsyncValue<HomeDhikrSummary>>((ref) {
  final itemsAsync = ref.watch(todayDhikrItemsProvider);
  final logsAsync = ref.watch(todayDhikrLogsProvider);

  return itemsAsync.whenData((items) {
    final logs = logsAsync.asData?.value ?? <DhikrLog>[];
    final logMap = {for (final l in logs) l.trackerItemId: l};

    final totalCompleted = logs.fold<int>(0, (s, l) => s + l.completedCount);
    final totalTarget = items.fold<int>(
      0,
      (s, item) => s + dhikrTargetFor(item, logMap[item.id]),
    );
    final completedItems = items.where((item) {
      final target = dhikrTargetFor(item, logMap[item.id]);
      final done = logMap[item.id]?.completedCount ?? 0;
      return target > 0 && done >= target;
    }).length;

    return HomeDhikrSummary(
      completedCount: totalCompleted,
      totalCount: totalTarget,
      completedItems: completedItems,
      totalItems: items.length,
    );
  });
});

// ─── Overall progress ─────────────────────────────────────────────────────────

final homeOverallProgressProvider = Provider<double>((ref) {
  final prayer = ref.watch(homePrayerSummaryProvider);
  final amal = ref.watch(homeAmalSummaryProvider);
  final dhikr = ref.watch(homeDhikrSummaryProvider);

  final progresses = <double>[];

  prayer.whenData((p) {
    if (p.total > 0) progresses.add(p.progress);
  });
  amal.whenData((a) {
    if (a.total > 0) progresses.add(a.progress);
  });
  dhikr.whenData((d) {
    if (d.totalCount > 0) progresses.add(d.progress);
  });

  if (progresses.isEmpty) return 0.0;
  return progresses.fold(0.0, (a, b) => a + b) / progresses.length;
});
