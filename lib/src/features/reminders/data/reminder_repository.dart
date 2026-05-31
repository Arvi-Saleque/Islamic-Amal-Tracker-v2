import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../tracker/data/tracker_repository.dart';

part 'reminder_repository_queries.dart';
part 'reminder_repository_save_fixed_time.dart';
part 'reminder_repository_save_prayer_relative.dart';
part 'reminder_repository_disable.dart';
part 'reminder_repository_tracker_flags.dart';
part 'reminder_repository_target_key.dart';

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepository(
    database: ref.watch(appDatabaseProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    trackerRepository: ref.watch(trackerRepositoryProvider),
  );
});

class ReminderRepository {
  ReminderRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
    required TrackerRepository trackerRepository,
  }) : _database = database,
       _idGenerator = idGenerator,
       _trackerRepository = trackerRepository;

  final AppDatabase _database;
  final IdGenerator _idGenerator;
  final TrackerRepository _trackerRepository;
}

List<int> decodeReminderDaysOfWeek(String? value) {
  if (value == null || value.trim().isEmpty) {
    return const <int>[];
  }

  return value
      .split(',')
      .map(int.tryParse)
      .whereType<int>()
      .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
      .toList(growable: false);
}
