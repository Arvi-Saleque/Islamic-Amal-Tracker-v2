import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/stats_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/providers/selected_daily_amal_date_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/providers/selected_dhikr_date_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/reading/providers/selected_reading_date_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/reflection/providers/selected_reflection_date_controller.dart';
import 'package:islamic_amal_tracker_v2/src/shared/providers/minute_ticker_provider.dart';

void main() {
  test('today-following selected dates roll forward after midnight', () {
    final initialNow = DateTime(2026, 8, 25, 23, 59);
    final nextDayNow = DateTime(2026, 8, 26, 0, 0);
    late _ControllableMinuteTicker ticker;

    final container = ProviderContainer(
      overrides: [
        minuteTickerProvider.overrideWith(() {
          ticker = _ControllableMinuteTicker(initialNow);
          return ticker;
        }),
      ],
    );
    addTearDown(container.dispose);

    _expectAllSelectedDates(container, DateTime(2026, 8, 25));

    ticker.emit(nextDayNow);

    _expectAllSelectedDates(container, DateTime(2026, 8, 26));
  });

  test('an explicitly selected historical date stays pinned at midnight', () {
    final initialNow = DateTime(2026, 8, 25, 23, 59);
    final historicalDate = DateTime(2026, 8, 24);
    late _ControllableMinuteTicker ticker;

    final container = ProviderContainer(
      overrides: [
        minuteTickerProvider.overrideWith(() {
          ticker = _ControllableMinuteTicker(initialNow);
          return ticker;
        }),
      ],
    );
    addTearDown(container.dispose);

    // Initialize every provider before changing its selection.
    _expectAllSelectedDates(container, DateTime(2026, 8, 25));

    container
        .read(selectedDailyAmalDateProvider.notifier)
        .selectDate(historicalDate);
    container
        .read(selectedDhikrDateProvider.notifier)
        .selectDate(historicalDate);
    container
        .read(selectedReadingDateProvider.notifier)
        .selectDate(historicalDate);
    container
        .read(selectedReflectionDateProvider.notifier)
        .selectDate(historicalDate);
    container.read(selectedStatsDateProvider.notifier).select(historicalDate);

    ticker.emit(DateTime(2026, 8, 26, 0, 0));

    _expectAllSelectedDates(container, historicalDate);
  });
}

void _expectAllSelectedDates(ProviderContainer container, DateTime expected) {
  expect(container.read(selectedDailyAmalDateProvider), expected);
  expect(container.read(selectedDhikrDateProvider), expected);
  expect(container.read(selectedReadingDateProvider), expected);
  expect(container.read(selectedReflectionDateProvider), expected);
  expect(container.read(selectedStatsDateProvider), expected);
}

class _ControllableMinuteTicker extends MinuteTicker {
  _ControllableMinuteTicker(this.initialNow);

  final DateTime initialNow;

  @override
  DateTime build() => initialNow;

  void emit(DateTime value) {
    state = value;
  }
}
