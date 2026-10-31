import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/routine_time_key.dart';
import 'data/routine_times_repository.dart';
import 'domain/routine_time.dart';

/// Every routine time: built-in ones (with the user's changes) and the
/// user's own.
final routineTimesProvider = StreamProvider<List<RoutineTime>>((ref) {
  return ref.watch(routineTimesRepositoryProvider).watchTimes();
});

/// Active routine items by time key, each list in that time's order.
final routineItemsByTimeProvider =
    StreamProvider<Map<RoutineTimeKey, List<TrackerItem>>>((ref) {
      return ref.watch(routineTimesRepositoryProvider).watchItemsByTime();
    });

/// The times the routine page lists (`visibleRoutineTimes`).
final visibleRoutineTimesProvider = FutureProvider<List<RoutineTime>>((
  ref,
) async {
  final times = await ref.watch(routineTimesProvider.future);
  final items = await ref.watch(routineItemsByTimeProvider.future);
  return visibleRoutineTimes(times, {
    for (final entry in items.entries)
      if (entry.value.isNotEmpty) entry.key,
  });
});
