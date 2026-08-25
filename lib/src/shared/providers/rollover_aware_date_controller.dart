import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_date_utils.dart';
import 'minute_ticker_provider.dart';

/// Keeps a selected calendar date on the current day across midnight while
/// preserving an explicitly selected historical date.
abstract class RolloverAwareDateController extends Notifier<DateTime> {
  @override
  DateTime build() {
    final initialNow = ref.read(minuteTickerProvider);
    ref.listen<DateTime>(minuteTickerProvider, _handleClockChange);
    return AppDateUtils.dateOnly(initialNow);
  }

  DateTime get currentDeviceTime => ref.read(minuteTickerProvider);

  void _handleClockChange(DateTime? previous, DateTime next) {
    if (previous == null) return;

    final previousDay = AppDateUtils.dateOnly(previous);
    final nextDay = AppDateUtils.dateOnly(next);
    if (AppDateUtils.isSameDate(previousDay, nextDay)) return;

    // Roll forward only when the controller was following "today". A user who
    // deliberately selected a historical date must remain on that date.
    if (AppDateUtils.isSameDate(state, previousDay)) {
      state = nextDay;
    }
  }
}
