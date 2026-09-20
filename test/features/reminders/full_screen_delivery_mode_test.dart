import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

void main() {
  group('full-screen reminder delivery modes', () {
    test('capabilities preserve Silent and Gentle behavior', () {
      expect(DeliveryMode.silentFullScreen.isFullScreen, isTrue);
      expect(DeliveryMode.silentFullScreen.isSilent, isTrue);
      expect(DeliveryMode.silentFullScreen.usesShortNotificationSound, isFalse);

      expect(DeliveryMode.gentleFullScreen.isFullScreen, isTrue);
      expect(DeliveryMode.gentleFullScreen.isSilent, isFalse);
      expect(DeliveryMode.gentleFullScreen.usesShortNotificationSound, isTrue);
    });

    test('only Strong Alarm uses alarm clock and mission behavior', () {
      for (final mode in DeliveryMode.values) {
        expect(mode.usesAlarmClock, mode == DeliveryMode.strongAlarm);
        expect(mode.supportsMission, mode == DeliveryMode.strongAlarm);
        expect(mode.supportsStrongSnooze, mode == DeliveryMode.strongAlarm);
      }
    });

    test('legacy partial values migrate without changing alert semantics', () {
      expect(
        deliveryModeFromValue('muted_alarm'),
        DeliveryMode.silentFullScreen,
      );
      expect(
        deliveryModeFromValue('gentle_beep_full_screen'),
        DeliveryMode.gentleFullScreen,
      );
      expect(
        deliveryModeFromValue('silent_full_screen'),
        DeliveryMode.silentFullScreen,
      );
      expect(
        deliveryModeFromValue('gentle_full_screen'),
        DeliveryMode.gentleFullScreen,
      );
    });
  });
}
