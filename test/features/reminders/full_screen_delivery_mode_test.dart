import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

void main() {
  group('full-screen reminder delivery modes', () {
    test('capabilities keep Silent and Gentle behaviour', () {
      expect(DeliveryMode.silentFullScreen.isFullScreen, isTrue);
      expect(DeliveryMode.silentFullScreen.isSilent, isTrue);
      expect(DeliveryMode.silentFullScreen.usesShortNotificationSound, isFalse);

      expect(DeliveryMode.gentleFullScreen.isFullScreen, isTrue);
      expect(DeliveryMode.gentleFullScreen.isSilent, isFalse);
      expect(DeliveryMode.gentleFullScreen.usesShortNotificationSound, isTrue);

      expect(DeliveryMode.gentleBeep.isFullScreen, isFalse);
      expect(DeliveryMode.silentNotification.isFullScreen, isFalse);
      expect(DeliveryMode.strongAlarm.isFullScreen, isFalse);
    });

    test('only Strong Alarm uses alarm clock and mission behaviour', () {
      for (final mode in DeliveryMode.values) {
        expect(mode.usesAlarmClock, mode == DeliveryMode.strongAlarm);
        expect(mode.supportsMission, mode == DeliveryMode.strongAlarm);
        expect(mode.supportsStrongSnooze, mode == DeliveryMode.strongAlarm);
      }
    });

    test('stored values parse, unknown ones fall back to gentle', () {
      expect(
        deliveryModeFromValue('silent_full_screen'),
        DeliveryMode.silentFullScreen,
      );
      expect(
        deliveryModeFromValue('gentle_full_screen'),
        DeliveryMode.gentleFullScreen,
      );
      expect(deliveryModeFromValue('strong_alarm'), DeliveryMode.strongAlarm);
      expect(deliveryModeFromValue('nonsense'), DeliveryMode.gentleBeep);
      expect(deliveryModeFromValue(null), DeliveryMode.gentleBeep);
      expect(isFullScreenDeliveryModeValue('gentle_full_screen'), isTrue);
      expect(isFullScreenDeliveryModeValue('gentle_beep'), isFalse);
    });
  });
}
