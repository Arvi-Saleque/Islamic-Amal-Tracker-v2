import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/widgets/home_widget_sign_out_cleanup_service.dart';

void main() {
  test('sign-out cleanup covers snapshots, pending actions and optimism', () {
    expect(PlatformHomeWidgetSignOutCleanup.dataKeys.toSet(), {
      'current_prayer_widget_snapshot_json',
      'amal_widget_snapshot_json',
      'dhikir_widget_snapshot_json',
      'routine_widget_snapshot_json',
      'pending_prayer_widget_actions_json',
      'pending_amal_widget_actions_json',
      'pending_dhikir_widget_actions_json',
      'last_prayer_widget_optimistic_snapshot_json',
      // Holds the prayer location, so it must not survive sign-out.
      'prayer_widget_engine_config_json',
    });
  });
}
