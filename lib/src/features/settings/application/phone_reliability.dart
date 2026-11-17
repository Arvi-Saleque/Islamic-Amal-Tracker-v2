import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/application/reliability_prompt.dart';

// "ফোন যেন রিমাইন্ডার না আটকায়" (2026-11-16): the phone settings that keep
// reminders, alarms, widgets and locks working while the app is closed, in
// one list. The Settings page, its "N টি বাকি" chip and the reliability
// prompt all read this list.

/// One phone setting the app needs.
enum PhoneCheck {
  notifications,
  exactAlarm,
  fullScreen,
  alarmChannel,
  battery,
  autoStart,
  usageAccess,
  overlay,
  location,
}

/// Where a check is shown on the page.
enum PhoneCheckGroup { alerts, background, locks, other }

PhoneCheckGroup phoneCheckGroup(PhoneCheck check) => switch (check) {
  PhoneCheck.notifications ||
  PhoneCheck.exactAlarm ||
  PhoneCheck.fullScreen ||
  PhoneCheck.alarmChannel => PhoneCheckGroup.alerts,
  PhoneCheck.battery || PhoneCheck.autoStart => PhoneCheckGroup.background,
  PhoneCheck.usageAccess || PhoneCheck.overlay => PhoneCheckGroup.locks,
  PhoneCheck.location => PhoneCheckGroup.other,
};

/// What the phone and the user's setup look like right now.
class PhoneCheckFacts {
  const PhoneCheckFacts({
    required this.notificationsAllowed,
    required this.exactAlarmAllowed,
    required this.fullScreenAllowed,
    required this.alarmChannelUrgent,
    required this.batteryUnrestricted,
    this.manufacturer,
    this.canOpenAutoStart = false,
    this.autoStartAcknowledged = false,
    this.locksOn = false,
    this.usageAccess = true,
    this.overlay = true,
    this.locationReady,
  });

  final bool notificationsAllowed;
  final bool exactAlarmAllowed;
  final bool fullScreenAllowed;
  final bool alarmChannelUrgent;
  final bool batteryUnrestricted;
  final String? manufacturer;

  /// The phone has an auto-start page the app can open.
  final bool canOpenAutoStart;

  /// The user said they turned auto-start on (Android can't tell).
  final bool autoStartAcknowledged;

  /// Any of the four locks is on (only then usage access and overlay
  /// matter).
  final bool locksOn;
  final bool usageAccess;
  final bool overlay;

  /// Null while it is being read.
  final bool? locationReady;
}

/// One row: the check and whether it is done.
class PhoneCheckRow {
  const PhoneCheckRow(this.check, {required this.ready});

  final PhoneCheck check;
  final bool ready;

  PhoneCheckGroup get group => phoneCheckGroup(check);

  /// Counted in "N টি বাকি". Location is optional: prayer times also work
  /// with a city picked by hand.
  bool get counts => check != PhoneCheck.location;

  @override
  bool operator ==(Object other) =>
      other is PhoneCheckRow && other.check == check && other.ready == ready;

  @override
  int get hashCode => Object.hash(check, ready);

  @override
  String toString() => 'PhoneCheckRow($check, ready: $ready)';
}

/// The rows to show, in page order. Auto-start only on brands whose battery
/// saver stops closed apps; usage access and overlay only while a lock is
/// on.
List<PhoneCheckRow> phoneCheckRows(PhoneCheckFacts facts) => [
  PhoneCheckRow(PhoneCheck.notifications, ready: facts.notificationsAllowed),
  PhoneCheckRow(PhoneCheck.exactAlarm, ready: facts.exactAlarmAllowed),
  PhoneCheckRow(PhoneCheck.fullScreen, ready: facts.fullScreenAllowed),
  PhoneCheckRow(PhoneCheck.alarmChannel, ready: facts.alarmChannelUrgent),
  PhoneCheckRow(PhoneCheck.battery, ready: facts.batteryUnrestricted),
  if (isAggressiveBatteryBrand(facts.manufacturer))
    PhoneCheckRow(PhoneCheck.autoStart, ready: facts.autoStartAcknowledged),
  if (facts.locksOn) ...[
    PhoneCheckRow(PhoneCheck.usageAccess, ready: facts.usageAccess),
    PhoneCheckRow(PhoneCheck.overlay, ready: facts.overlay),
  ],
  PhoneCheckRow(PhoneCheck.location, ready: facts.locationReady ?? true),
];

/// How many counted rows still need the user.
int phoneChecksMissing(List<PhoneCheckRow> rows) =>
    rows.where((row) => row.counts && !row.ready).length;

/// The rows the reliability prompt asks for: the ones that keep the prayer
/// widget and prayer reminders on time, and only those still missing.
List<PhoneCheckRow> phoneCheckPromptRows(List<PhoneCheckRow> rows) => [
  for (final row in rows)
    if (!row.ready &&
        switch (row.check) {
          PhoneCheck.notifications ||
          PhoneCheck.exactAlarm ||
          PhoneCheck.fullScreen ||
          PhoneCheck.battery ||
          PhoneCheck.autoStart => true,
          _ => false,
        })
      row,
];

/// "I turned auto-start on" (kept with the reliability prompt's answers).
final autoStartAcknowledgedProvider =
    NotifierProvider<AutoStartAcknowledgedController, bool>(
      AutoStartAcknowledgedController.new,
    );

class AutoStartAcknowledgedController extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(reliabilityPromptStoreProvider).read().autoStartAcknowledged;

  Future<void> acknowledge() async {
    await ref.read(reliabilityPromptStoreProvider).acknowledgeAutoStart();
    state = true;
  }
}
