import 'dart:convert';

import '../../../core/database/app_database.dart';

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
  });

  factory ReminderOccurrenceMetadata.forRule({
    required ReminderRule rule,
    required DateTime triggerAt,
    int? notificationId,
    String? nativeAlarmId,
  }) {
    return ReminderOccurrenceMetadata(
      ruleId: rule.id,
      occurrenceId: reminderOccurrenceId(rule.id, triggerAt),
      scheduledTriggerMillis: triggerAt.millisecondsSinceEpoch,
      deliveryMode: rule.deliveryMode,
      scheduleType: rule.scheduleType,
      targetType: rule.targetType,
      targetId: rule.targetId,
      notificationId: notificationId,
      nativeAlarmId: nativeAlarmId,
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
