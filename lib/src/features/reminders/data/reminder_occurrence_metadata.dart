import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';

String reminderOccurrenceId(String ruleId, DateTime triggerAt) {
  return '$ruleId:${triggerAt.millisecondsSinceEpoch}';
}

class ReminderOccurrenceMetadata {
  const ReminderOccurrenceMetadata({
    required this.ruleId,
    required this.occurrenceId,
    required this.scheduledTriggerMillis,
    required this.deliveryMode,
    required this.scheduleType,
    required this.targetType,
    required this.targetId,
    this.notificationId,
    this.nativeAlarmId,
    this.diagnostic = false,
    this.missionRequired = false,
    this.missionType,
    this.missionTarget,
    this.missionDhikrText,
    this.missionInactivityTimeoutSeconds = 10,
    this.snoozeAllowed = true,
    this.maxSnoozeCount = 2,
  });

  factory ReminderOccurrenceMetadata.forRule({
    required ReminderRule rule,
    required DateTime triggerAt,
    int? notificationId,
    String? nativeAlarmId,
    String? occurrenceId,
  }) {
    final deliveryMode = deliveryModeFromValue(rule.deliveryMode);
    return ReminderOccurrenceMetadata(
      ruleId: rule.id,
      occurrenceId: occurrenceId ?? reminderOccurrenceId(rule.id, triggerAt),
      scheduledTriggerMillis: triggerAt.millisecondsSinceEpoch,
      deliveryMode: rule.deliveryMode,
      scheduleType: rule.scheduleType,
      targetType: rule.targetType,
      targetId: rule.targetId,
      notificationId: notificationId,
      nativeAlarmId: nativeAlarmId,
      missionRequired:
          deliveryMode.supportsMission &&
          rule.missionType != null &&
          rule.missionType!.isNotEmpty,
      missionType: rule.missionType,
      missionTarget: rule.missionTarget,
      missionDhikrText: rule.missionDhikrText,
      missionInactivityTimeoutSeconds: 10,
      snoozeAllowed: rule.snoozePolicy != 'disabled',
      maxSnoozeCount: 2,
    );
  }

  factory ReminderOccurrenceMetadata.fromJson(Map<String, Object?> json) {
    return ReminderOccurrenceMetadata(
      ruleId: json['ruleId'] as String,
      occurrenceId: json['occurrenceId'] as String,
      scheduledTriggerMillis: (json['scheduledTriggerMillis'] as num).toInt(),
      deliveryMode: json['deliveryMode'] as String,
      scheduleType: json['scheduleType'] as String,
      targetType: json['targetType'] as String,
      targetId: json['targetId'] as String,
      notificationId: (json['notificationId'] as num?)?.toInt(),
      nativeAlarmId: json['nativeAlarmId'] as String?,
      diagnostic: json['diagnostic'] == true,
      missionRequired: json['missionRequired'] == true,
      missionType: json['missionType'] as String?,
      missionTarget: (json['missionTarget'] as num?)?.toInt(),
      missionDhikrText: json['missionDhikrText'] as String?,
      missionInactivityTimeoutSeconds:
          (json['missionInactivityTimeoutSeconds'] as num?)?.toInt() ?? 10,
      snoozeAllowed: json['snoozeAllowed'] as bool? ?? true,
      maxSnoozeCount: (json['maxSnoozeCount'] as num?)?.toInt() ?? 2,
    );
  }

  final String ruleId;
  final String occurrenceId;
  final int scheduledTriggerMillis;
  final String deliveryMode;
  final String scheduleType;
  final String targetType;
  final String targetId;
  final int? notificationId;
  final String? nativeAlarmId;
  final bool diagnostic;
  final bool missionRequired;
  final String? missionType;
  final int? missionTarget;
  final String? missionDhikrText;
  final int missionInactivityTimeoutSeconds;
  final bool snoozeAllowed;
  final int maxSnoozeCount;

  DateTime get scheduledTrigger =>
      DateTime.fromMillisecondsSinceEpoch(scheduledTriggerMillis);

  Map<String, Object?> toJson() => {
    'ruleId': ruleId,
    'occurrenceId': occurrenceId,
    'scheduledTriggerMillis': scheduledTriggerMillis,
    'deliveryMode': deliveryMode,
    'scheduleType': scheduleType,
    'targetType': targetType,
    'targetId': targetId,
    if (notificationId != null) 'notificationId': notificationId,
    if (nativeAlarmId != null) 'nativeAlarmId': nativeAlarmId,
    if (diagnostic) 'diagnostic': true,
    if (missionRequired) 'missionRequired': true,
    if (missionType != null) 'missionType': missionType,
    if (missionTarget != null) 'missionTarget': missionTarget,
    if (missionDhikrText != null) 'missionDhikrText': missionDhikrText,
    'missionInactivityTimeoutSeconds': missionInactivityTimeoutSeconds,
    'snoozeAllowed': snoozeAllowed,
    'maxSnoozeCount': maxSnoozeCount,
  };

  String encodePayload() => jsonEncode({'kind': 'reminder', ...toJson()});

  static ReminderOccurrenceMetadata? tryDecodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, Object?> || decoded['kind'] != 'reminder') {
        return null;
      }
      return ReminderOccurrenceMetadata.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }
}

class NativeStrongAlarmTrigger {
  const NativeStrongAlarmTrigger({
    required this.ruleId,
    required this.occurrenceId,
    required this.triggerAtMillis,
    required this.payload,
    this.title,
    this.body,
    this.tone,
    this.snoozeMinutes,
    this.missionRequired = false,
    this.missionType,
    this.missionTarget,
    this.missionDhikrText,
    this.missionInactivityTimeoutSeconds = 10,
    this.snoozeAllowed = true,
    this.maxSnoozeCount = 2,
  });

  final String ruleId;
  final String occurrenceId;
  final int triggerAtMillis;
  final String? payload;
  final String? title;
  final String? body;
  final String? tone;
  final int? snoozeMinutes;
  final bool missionRequired;
  final String? missionType;
  final int? missionTarget;
  final String? missionDhikrText;
  final int missionInactivityTimeoutSeconds;
  final bool snoozeAllowed;
  final int maxSnoozeCount;

  static String? _nonBlankString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static NativeStrongAlarmTrigger? tryParse(Object? arguments) {
    if (arguments is! Map) return null;

    final ruleId = _nonBlankString(arguments['ruleId']);
    if (ruleId == null) return null;

    final occurrenceId =
        _nonBlankString(arguments['occurrenceId']) ??
        _nonBlankString(arguments['alarmId']);

    if (occurrenceId == null) return null;

    int timeout = 10;
    if (arguments['missionInactivityTimeoutSeconds'] is num) {
      timeout = (arguments['missionInactivityTimeoutSeconds'] as num).toInt();
    }
    if (timeout <= 0) timeout = 10;

    int maxSnooze = 2;
    if (arguments['maxSnoozeCount'] is num) {
      maxSnooze = (arguments['maxSnoozeCount'] as num).toInt();
    }
    if (maxSnooze < 0) maxSnooze = 2;

    int? getInt(String key) {
      final val = arguments[key];
      if (val is num) return val.toInt();
      return null;
    }

    String? getString(String key) {
      final val = arguments[key];
      if (val is String) return val;
      return null;
    }

    return NativeStrongAlarmTrigger(
      ruleId: ruleId,
      occurrenceId: occurrenceId,
      triggerAtMillis: getInt('triggerAtMillis') ?? 0,
      payload: getString('payload'),
      title: getString('title'),
      body: getString('body'),
      tone: getString('tone'),
      snoozeMinutes: getInt('snoozeMinutes'),
      missionRequired: arguments['missionRequired'] == true,
      missionType: getString('missionType'),
      missionTarget: getInt('missionTarget'),
      missionDhikrText: getString('missionDhikrText'),
      missionInactivityTimeoutSeconds: timeout,
      snoozeAllowed: arguments['snoozeAllowed'] != false,
      maxSnoozeCount: maxSnooze,
    );
  }
}
