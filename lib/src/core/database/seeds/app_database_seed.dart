import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';
import '../database_enums.dart';
import '../default_tracker_category_identity.dart';

part 'prayer_seed.dart';
part 'tracker_category_seed.dart';
part 'dua_category_seed.dart';
part 'dua_entry_seed.dart';
part 'default_settings_seed.dart';
part 'core_reminders_seed.dart';

extension AppDatabaseSeed on AppDatabase {
  Future<void> seedInitialData() async {
    await transaction(() async {
      await _seedPrayerDefinitions();
      await _seedTrackerCategories();
      await _seedDuaCategories();
      await _seedDuaEntries();
      await _seedCoreReminders();
    });
  }
}
