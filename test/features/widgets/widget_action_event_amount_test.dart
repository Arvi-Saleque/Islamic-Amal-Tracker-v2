import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/widget_action_event.dart';

/// Durood/Istighfar "Recited" taps reuse the Dhikir widget event with an amount.
void main() {
  Map<String, dynamic> event({Object? amount}) => {
    'id': 'e1',
    'type': 'increment_dhikir_count',
    'trackerItemId': 'item',
    'dateIso': '2026-10-20',
    'createdAtIso': '2026-10-20T10:00:00+06:00',
    'source': 'android_dhikr_reminder',
    'amount': ?amount,
  };

  test('widget taps without amount add one', () {
    final e = WidgetActionEvent.fromJson(event());
    expect(e.amount, 1);
    expect(e.toJson().containsKey('amount'), isFalse);
  });

  test('reminder taps carry their amount', () {
    final e = WidgetActionEvent.fromJson(event(amount: 11));
    expect(e.amount, 11);
    expect(e.toJson()['amount'], 11);
    expect(e.copyWith(synced: true).amount, 11);
  });

  test('bad amounts are clamped', () {
    expect(WidgetActionEvent.fromJson(event(amount: 0)).amount, 1);
    expect(WidgetActionEvent.fromJson(event(amount: 99999)).amount, 1000);
    expect(WidgetActionEvent.fromJson(event(amount: 'x')).amount, 1);
  });
}
