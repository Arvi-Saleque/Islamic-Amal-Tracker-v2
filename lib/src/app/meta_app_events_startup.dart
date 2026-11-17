import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/analytics/meta_app_events.dart';
import '../features/prayer/data/prayer_repository.dart';

/// App start: SDK logs in debug builds, and the one-time check that keeps
/// installs which already had prayer marks from sending
/// `first_prayer_logged` (see [FirstPrayerEvent]). Install and app-open
/// events need nothing here: the SDK logs them itself.
final metaAppEventsStartupProvider = FutureProvider<void>((ref) async {
  try {
    final sink = ref.read(adEventsSinkProvider);
    if (sink is MetaAdEventsSink) await sink.enableDebugLogging();
    await ref
        .read(firstPrayerEventProvider)
        .checkBaseline(ref.read(prayerRepositoryProvider).hasAnyPrayedMark);
  } catch (_) {
    // Never in the way of the app.
  }
});
