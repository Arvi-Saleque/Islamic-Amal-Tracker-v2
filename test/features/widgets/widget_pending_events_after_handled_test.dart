import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/widget_action_event.dart';

WidgetActionEvent _event(String id, {int amount = 1}) => WidgetActionEvent(
  id: id,
  type: 'increment_dhikir_count',
  prayerKey: null,
  partId: null,
  partType: null,
  trackerItemId: 'item',
  dateIso: '2026-10-21',
  createdAtIso: '2026-10-21T10:00:00',
  source: 'android_home_widget',
  synced: false,
  amount: amount,
);

void main() {
  test('a tap added while syncing is kept', () {
    final remaining = pendingWidgetEventsAfterHandled(
      [_event('a'), _event('b'), _event('new')],
      {'a': 1, 'b': 1},
    );
    expect(remaining.map((e) => e.id), ['new']);
  });

  test('taps merged into an entry being applied are kept', () {
    // Read with amount 5, native added 3 more to the same entry meanwhile.
    final remaining = pendingWidgetEventsAfterHandled(
      [_event('a', amount: 8)],
      {'a': 5},
    );
    expect(remaining.single.id, 'a');
    expect(remaining.single.amount, 3);
  });

  test('events that failed to apply stay for the next try', () {
    final remaining = pendingWidgetEventsAfterHandled(
      [_event('ok'), _event('retry')],
      {'ok': 1},
    );
    expect(remaining.map((e) => e.id), ['retry']);
  });
}
