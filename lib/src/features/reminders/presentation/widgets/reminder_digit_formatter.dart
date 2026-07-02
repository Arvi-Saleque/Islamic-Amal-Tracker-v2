import '../../../../core/utils/app_number_formatter.dart';

String localizeReminderDigits(String text, String localeName) {
  return AppNumberFormatter.localizeDigits(text, localeName);
}

String localizeReminderCount(int count, String localeName) {
  return localizeReminderDigits(count.toString(), localeName);
}
