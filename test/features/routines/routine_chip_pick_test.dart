import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/providers/routine_focus_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/providers/routine_view_providers.dart';

/// A picked chip does not last for ever (routine review #5, #6,
/// 2026-11-18).
void main() {
  late ProviderContainer container;
  late _Day day;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        todayDateProvider.overrideWith((ref) => ref.watch(_dayProvider)),
      ],
    );
    day = container.read(_dayProvider.notifier);
    // The page watches the pick; keep it alive like the page does.
    container.listen(routineSelectedChipProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  String? picked() => container.read(routineSelectedChipProvider);
  RoutineSelectedChipController chips() =>
      container.read(routineSelectedChipProvider.notifier);

  test("picking a chip ends Home's request", () {
    container.read(routineFocusRequestProvider.notifier).request('fajr');
    chips().select('fajr', clockChipId: 'dhuhr');
    expect(picked(), 'fajr');
    expect(container.read(routineFocusRequestProvider), isNull);
  });

  test('a pick lasts until the clock moves on to another time', () {
    chips().select('fajr', clockChipId: 'dhuhr');
    chips().followClock('dhuhr');
    expect(picked(), 'fajr');

    chips().followClock('asr');
    expect(picked(), isNull);
  });

  test('a new day starts without a pick', () {
    chips().select('fajr', clockChipId: 'dhuhr');
    day.set(DateTime(2026, 11, 19));
    expect(picked(), isNull);
  });
}

final _dayProvider = NotifierProvider<_Day, DateTime>(_Day.new);

class _Day extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime(2026, 11, 18);

  void set(DateTime value) => state = value;
}
