import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/takbir_ula_streak.dart';
import 'prayer_repository.dart';

/// How far back the streak is read (beyond the 40-day goal, so a long
/// streak keeps counting up to this).
const takbirUlaLookbackDays = 120;

/// The takbir-e-ula streak as of [today] (a calendar day).
final takbirUlaProgressProvider =
    StreamProvider.family<TakbirUlaProgress, DateTime>((ref, today) {
      final from = DateTime(
        today.year,
        today.month,
        today.day - takbirUlaLookbackDays,
      );
      return ref
          .watch(prayerRepositoryProvider)
          .watchPrayerLogsBetween(from, today)
          .map((logs) => takbirUlaProgress(logs, today));
    });

/// One Stats period's takbir-e-ula count.
typedef TakbirUlaPeriodRequest = ({DateTime start, DateTime end});

final takbirUlaPeriodProvider = StreamProvider.autoDispose
    .family<TakbirUlaPeriod, TakbirUlaPeriodRequest>((ref, request) {
      return ref
          .watch(prayerRepositoryProvider)
          .watchPrayerLogsBetween(request.start, request.end)
          .map(
            (logs) => takbirUlaPeriod(
              logs,
              start: request.start,
              end: request.end,
              today: DateTime.now(),
            ),
          );
    });
