import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/seeds/app_database_seed.dart';

void main() {
  group('Dua Category Integrity Test', () {
    test(
      'All seeded entries must have a corresponding seeded category',
      () async {
        // Create an in-memory database
        final db = AppDatabase.forTesting(
          DatabaseConnection(NativeDatabase.memory()),
        );
        await db.seedInitialData();

        final entries = await db.select(db.duaEntries).get();
        final categories = await db.select(db.duaCategories).get();

        final categoryIds = categories.map((e) => e.id).toSet();

        final orphanEntries = entries
            .where((e) => !categoryIds.contains(e.categoryId))
            .toList();

        if (orphanEntries.isNotEmpty) {
          final sample = orphanEntries
              .take(3)
              .map((e) => '${e.id} -> ${e.categoryId}')
              .join(', ');
          fail(
            'Found ${orphanEntries.length} orphaned entries. Example: $sample',
          );
        }

        expect(
          orphanEntries,
          isEmpty,
          reason: 'Every entry must belong to a valid category',
        );

        final hasLegacyCategory = categories.any(
          (c) => c.id == 'dua_category_masnun_প্রতিদিনের',
        );
        final hasLegacyEntry = entries.any(
          (e) => e.categoryId == 'dua_category_masnun_প্রতিদিনের',
        );

        expect(
          hasLegacyCategory,
          isFalse,
          reason: 'Legacy category should not be in seed data',
        );
        expect(
          hasLegacyEntry,
          isFalse,
          reason: 'No entries should reference legacy category',
        );

        await db.close();
      },
    );
  });
}
