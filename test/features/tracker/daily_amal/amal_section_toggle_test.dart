import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/models/amal_time_group.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/providers/amal_view_controller.dart';

void main() {
  test('a tap closes an open time and opens it again', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    bool openOf(String key, bool inGroup) => amalSectionOpen(
      container.read(amalSectionToggleProvider),
      key,
      inPickedGroup: inGroup,
    );

    // The picked prayer's time starts open, another time closed.
    expect(openOf('after_fajr', true), isTrue);
    expect(openOf('after_isha', false), isFalse);

    final toggles = container.read(amalSectionToggleProvider.notifier);
    toggles.toggle('after_fajr', open: true);
    expect(openOf('after_fajr', true), isFalse);
    toggles.toggle('after_fajr', open: false);
    expect(openOf('after_fajr', true), isTrue);

    // Times open and close on their own.
    toggles.toggle('after_isha', open: false);
    expect(openOf('after_isha', false), isTrue);
    expect(openOf('after_fajr', true), isTrue);
  });

  test('picking a prayer on the sun path starts the toggles over', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container
        .read(amalSectionToggleProvider.notifier)
        .toggle('after_fajr', open: true);
    container
        .read(amalViewChoiceProvider.notifier)
        .pick(AmalViewChoice.group(AmalTimeGroup.prayers.first));
    expect(container.read(amalSectionToggleProvider), isEmpty);
  });
}
