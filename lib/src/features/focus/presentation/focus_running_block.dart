import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/database/database_provider.dart';
import '../../../shared/providers/minute_ticker_provider.dart';
import '../../day_planner/data/planner_clock.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../routine_times/routine_times_providers.dart';

/// The routine time ("my day" block) running now: its end and name, or
/// null. Used by the "until the time ends" focus mode.
final focusRunningBlockProvider =
    FutureProvider<({DateTime end, String name, String? timeKey, String? category})?>((
      ref,
    ) async {
      final today = ref.watch(todayDateProvider);
      final now = ref.watch(minuteTickerProvider);
      final view = await ref.watch(routineDayViewProvider(today).future);
      final minute = plannerMinuteNow(now, view.timezone);
      final block = view.plan.blockAt(minute);
      if (block == null) return null;
      final end = DateTime.now().add(
        Duration(minutes: block.span.end - minute),
      );
      final time = view.timeOf(block);
      final db = ref.read(appDatabaseProvider);
      final l10n = await loadBackgroundL10n(db);
      return (
        end: DateTime(end.year, end.month, end.day, end.hour, end.minute),
        name: time == null ? '' : routineTimeName(l10n, time),
        timeKey: time?.key.value,
        category: time?.category,
      );
    });
