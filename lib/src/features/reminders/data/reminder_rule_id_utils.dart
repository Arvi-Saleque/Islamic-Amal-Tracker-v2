String baseReminderRuleId(String id) {
  final match = RegExp(r'^(.*)_\d{4}-\d{2}-\d{2}$').firstMatch(id);
  if (match == null) return id;
  return match.group(1) ?? id;
}
