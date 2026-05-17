import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../data/reminder_repository.dart';

final allRemindersProvider = StreamProvider<List<ReminderRule>>((ref) {
  return ref.watch(reminderRepositoryProvider).watchEnabledRules();
});
