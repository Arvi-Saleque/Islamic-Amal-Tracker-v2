import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';

final reminderCategoryRepositoryProvider = Provider<ReminderCategoryRepository>(
  (ref) {
    return ReminderCategoryRepository(
      database: ref.watch(appDatabaseProvider),
      idGenerator: ref.watch(idGeneratorProvider),
    );
  },
);

class ReminderCategoryRepository {
  ReminderCategoryRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Stream<List<ReminderCategory>> watchReminderCategories() {
    return (_database.select(_database.reminderCategories)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .watch();
  }

  Future<List<ReminderCategory>> getReminderCategories() async {
    return (_database.select(_database.reminderCategories)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .get();
  }

  Future<String> createReminderCategory({
    required String name,
    String? iconKey,
    String? colorToken,
    bool isDefault = false,
    int sortOrder = 0,
  }) async {
    final id = _idGenerator.newId();
    final now = DateTime.now();

    await _database
        .into(_database.reminderCategories)
        .insert(
          ReminderCategoriesCompanion.insert(
            id: id,
            name: name,
            iconKey: Value(iconKey),
            colorToken: Value(colorToken),
            isDefault: Value(isDefault),
            sortOrder: Value(sortOrder),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    return id;
  }

  Future<void> softDeleteReminderCategory(String id) async {
    final now = DateTime.now();
    await (_database.update(_database.reminderCategories)
          ..where((t) => t.id.equals(id)))
        .write(ReminderCategoriesCompanion(deletedAt: Value(now)));
  }

  Future<void> ensureDefaultReminderCategories() async {
    final existing =
        await (_database.select(_database.reminderCategories)
              ..where((t) => t.deletedAt.isNull())
              ..where((t) => t.isDefault.equals(true)))
            .get();

    if (existing.isNotEmpty) return;

    final defaults = [
      ('Personal', 'person_rounded', 'settings', 0),
      ('Worship', 'mosque_rounded', 'prayer', 1),
      ('Study', 'school_rounded', 'reading', 2),
      ('Family', 'family_restroom_rounded', 'dua', 3),
      ('Finance', 'account_balance_wallet_rounded', 'settings', 4),
      ('Health', 'favorite_rounded', 'amal', 5),
      ('Other', 'label_rounded', 'settings', 6),
    ];

    await _database.transaction(() async {
      for (final def in defaults) {
        // Double check existence by name to avoid duplicate defaults
        final matches =
            await (_database.select(_database.reminderCategories)
                  ..where((t) => t.name.equals(def.$1))
                  ..where((t) => t.deletedAt.isNull()))
                .get();

        if (matches.isEmpty) {
          await createReminderCategory(
            name: def.$1,
            iconKey: def.$2,
            colorToken: def.$3,
            isDefault: true,
            sortOrder: def.$4,
          );
        }
      }
    });
  }
}
