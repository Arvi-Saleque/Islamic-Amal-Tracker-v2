import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/controllers/reminder_form_controller.dart';

void main() {
  test('new reminder can start with a requested delivery mode', () {
    final controller = ReminderFormController(
      initialDeliveryMode: DeliveryMode.silentNotification,
    );
    addTearDown(controller.dispose);

    expect(controller.value.deliveryMode, DeliveryMode.silentNotification);
  });

  test('new reminder defaults to gentle delivery mode', () {
    final controller = ReminderFormController();
    addTearDown(controller.dispose);

    expect(controller.value.deliveryMode, DeliveryMode.gentleBeep);
  });

  test('switching away from Strong Alarm clears hidden mission state', () {
    final controller = ReminderFormController(
      initialDeliveryMode: DeliveryMode.strongAlarm,
    );
    addTearDown(controller.dispose);
    controller.setMissionType('dhikr');
    controller.setMissionTarget(33);
    controller.setMissionDhikrText('SubhanAllah');

    controller.setDeliveryMode(DeliveryMode.gentleFullScreen);

    expect(controller.value.deliveryMode, DeliveryMode.gentleFullScreen);
    expect(controller.value.missionType, isNull);
    expect(controller.value.missionTarget, isNull);
    expect(controller.value.missionDhikrText, isNull);
  });
}
