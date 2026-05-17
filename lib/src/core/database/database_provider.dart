import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'app_database_seed.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final databaseSeedProvider = FutureProvider<void>((ref) async {
  ref.keepAlive();
  final database = ref.watch(appDatabaseProvider);
  await database.seedInitialData();
});
