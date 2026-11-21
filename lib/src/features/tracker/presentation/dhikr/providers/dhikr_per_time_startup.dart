import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/database_provider.dart';
import '../../../../../shared/providers/minute_ticker_provider.dart';
import '../../../data/tracker_repository.dart';

/// Puts the dhikr in routine times on the "প্রতিবার" rule
/// (`normalizeDhikrPerTimeTargets`) on app start and again when the day
/// changes (items another device or an older build wrote). Returns how many
/// items changed.
final dhikrPerTimeStartupProvider = FutureProvider<int>((ref) async {
  ref.watch(
    minuteTickerProvider.select(
      (now) => DateTime(now.year, now.month, now.day),
    ),
  );
  try {
    await ref.watch(databaseSeedProvider.future);
    final changed = await ref
        .read(trackerRepositoryProvider)
        .normalizeDhikrPerTimeTargets();
    if (changed > 0) debugPrint('Dhikr per-time targets: $changed item(s).');
    return changed;
  } catch (error, stackTrace) {
    debugPrint('Dhikr per-time targets failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    return 0;
  }
});
