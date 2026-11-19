import '../../../core/database/app_database.dart';
import '../domain/excused_period.dart';
import '../domain/prayer_gender.dart';

/// Whether [day] is one of a sister's excused days (the profile switch is
/// on, she chose "বোন", and the day is inside the 10 days). Read straight
/// from the database, so the notification scheduler can use it.
Future<bool> isExcusedPeriodDay(AppDatabase database, DateTime day) async {
  final rows =
      await (database.select(database.appSettings)..where(
            (setting) => setting.key.isIn([
              prayerGenderSettingKey,
              prayerExcusedPeriodSettingKey,
            ]),
          ))
          .get();
  String? value(String key) => rows
      .where((row) => row.key == key && row.deletedAt == null)
      .firstOrNull
      ?.value;
  if (prayerGenderFromValue(value(prayerGenderSettingKey)) !=
      PrayerGender.female) {
    return false;
  }
  final start = parseExcusedPeriodStart(value(prayerExcusedPeriodSettingKey));
  return start != null && excusedPeriodCovers(start, day);
}
