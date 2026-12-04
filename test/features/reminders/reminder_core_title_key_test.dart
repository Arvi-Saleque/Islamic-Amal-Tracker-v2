import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_message_text.dart';

/// 2.3.7 customer: a core Maghrib reminder whose row had no title key showed
/// "Maghrib Prayer" in a Bangla app and no countdown on the full screen.
void main() {
  late AppDatabase database;
  setUp(() => database = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => database.close());

  Future<ReminderRule> rule(String id, {String? titleKey, bool core = true}) async {
    await database.into(database.reminderRules).insert(
      ReminderRulesCompanion.insert(
        id: id,
        targetType: 'prayer',
        targetId: 'maghrib',
        title: 'Maghrib Prayer',
        titleKey: Value(titleKey),
        isCore: Value(core),
      ),
    );
    return (database.select(database.reminderRules)
          ..where((r) => r.id.equals(id)))
        .getSingle();
  }

  test('a core rule without a key uses its own key and countdown', () async {
    final r = await rule('core_prayer_maghrib');
    expect(reminderTitleKeyOf(r), 'core_reminder_maghrib');
    expect(countdownPrayerFor(r), 'maghrib');
  });

  test('a stored key wins, and other rules get nothing', () async {
    expect(
      reminderTitleKeyOf(await rule('core_prayer_asr', titleKey: 'core_reminder_asr')),
      'core_reminder_asr',
    );
    final own = await rule('core_prayer_fajr', core: false);
    expect(reminderTitleKeyOf(own), isNull);
    expect(countdownPrayerFor(own), isNull);
  });

  test('a core rule pulled with the server id is found by its target', () async {
    final r = await rule('6a1f0c2e-9b7d-4e1a-8c55-2d3f4b5a6c7d');
    expect(reminderTitleKeyOf(r), 'core_reminder_maghrib');
    expect(countdownPrayerFor(r), 'maghrib');
  });
}
