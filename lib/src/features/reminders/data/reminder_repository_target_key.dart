part of 'reminder_repository.dart';

class ReminderTargetKey {
  const ReminderTargetKey({
    this.ownerId,
    this.familyId,
    this.memberId,
    required this.targetType,
    required this.targetId,
  });

  factory ReminderTargetKey.local({
    required ReminderTargetType targetType,
    required String targetId,
  }) {
    return ReminderTargetKey(targetType: targetType.value, targetId: targetId);
  }

  factory ReminderTargetKey.localTargetType(ReminderTargetType targetType) {
    return ReminderTargetKey(targetType: targetType.value, targetId: '');
  }

  final String? ownerId;
  final String? familyId;
  final String? memberId;
  final String targetType;
  final String targetId;

  String get debugLabel {
    final ownerScope = [
      if (ownerId != null) 'user:$ownerId',
      if (familyId != null) 'family:$familyId',
      if (memberId != null) 'member:$memberId',
    ];
    return [...ownerScope, '$targetType:$targetId'].join('/');
  }
}

extension ReminderRulesTargetKeyFilter on $ReminderRulesTable {
  Expression<bool> matchesReminderTargetKey(ReminderTargetKey key) {
    // Today the local logical scope is targetType + targetId. Keep this filter
    // centralized so cloud ownership can extend it with user/family/member scope.
    return targetType.equals(key.targetType) & targetId.equals(key.targetId);
  }
}
